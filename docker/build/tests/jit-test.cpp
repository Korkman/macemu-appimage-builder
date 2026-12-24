// Runs PowerPC instructions through the SheepShaver JIT and its interpreter and compares registers and memory.
// Built and run by jit-test.sh. Each case runs in its own process, so a crash only fails that case.
#include "sysdeps.h"
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include "vm_alloc.h"
#include "sigsegv.h"
#include "cpu/vm.hpp"
// run_block() calls the generated code directly
#define private public
#define protected public
#include "cpu/ppc/ppc-cpu.hpp"
#undef private
#undef protected

// what the emulator normally provides
#ifdef USE_BSS_LOWMEM
uint8 gZeroPage[0x3000], gKernelData[0x2000];
#endif
uint32 RAMBase = 0x10000000, ROMBase = 0x70000000, ROMEnd = 0x70500000;
uint32 PVR = 0x000c0000;
int64 TimebaseSpeed = 25000000;
uint64 GetTicks_usec() { return 0; }
bool PrefsFindBool(const char *) { return false; }
struct powerpc_registers;
void HandleInterrupt(powerpc_registers *) {}
class basic_dyngen;
void init_emul_op_trampolines(basic_dyngen &) {}

enum { EXIT_OK = 0, EXIT_MISMATCH = 2, EXIT_FAULT = 3, EXIT_R15 = 4, EXIT_NO_BLOCK = 5 };
static const uint32 CODE = 0x10001000, RETURN_OPCODE = 6u << 26;

static sigsegv_return_t on_segv(sigsegv_info_t *info)
{
	fprintf(stderr, "unhandled access to %p\n", (void *)sigsegv_get_fault_address(info));
	_exit(EXIT_FAULT);
}

struct test_cpu : powerpc_cpu {
	void do_return(uint32) { spcflags().set(SPCFLAG_CPU_EXEC_RETURN); }
	test_cpu() {
		static const instr_info_t return_op[] = {
			{ "return", (execute_pmf)&test_cpu::do_return, PPC_I(MAX), D_form, 6, 0, CFLOW_JUMP }
		};
		init_decoder_entry(return_op);
	}
	uint32 &r(int i) { return gpr(i); }
	double &f(int i) { return fpr(i); }
	powerpc_vr &v(int i) { return vr(i); }
	uint32 get_cr() { return cr().get(); }
	void reset_flags() { cr().set(0); xer().set(0); }
};

#define D(op, rt, ra, d)	((uint32)(op) << 26 | (rt) << 21 | (ra) << 16 | ((d) & 0xffff))
#define X(rt, ra, rb, xo)	(31u << 26 | (rt) << 21 | (ra) << 16 | (rb) << 11 | (xo) << 1)
#define FA(d, a, b, c, xo)	(63u << 26 | (d) << 21 | (a) << 16 | (b) << 11 | (c) << 6 | (xo) << 1)
#define V(d, a, b, xo)		(4u << 26 | (d) << 21 | (a) << 16 | (b) << 11 | (xo))

struct test_case { const char *name; uint32 op, op2; };

// r4 holds the address, r6 is 16
static const test_case memory_cases[] = {
	{"lwz", D(32,3,4,8)}, {"lwz0", D(32,3,4,0)}, {"lwzneg", D(32,3,4,-8)}, {"lwzu", D(33,3,4,8)},
	{"lbz", D(34,3,4,1)}, {"lbz0", D(34,3,4,0)}, {"lbzu", D(35,3,4,1)},
	{"lhz", D(40,3,4,2)}, {"lhz0", D(40,3,4,0)}, {"lha", D(42,3,4,2)}, {"lha0", D(42,3,4,0)},
	{"stw", D(36,5,4,8)}, {"stw0", D(36,5,4,0)}, {"stwneg", D(36,5,4,-8)}, {"stwu", D(37,5,4,8)},
	{"stb", D(38,5,4,1)}, {"stb0", D(38,5,4,0)}, {"sth", D(44,5,4,2)}, {"sth0", D(44,5,4,0)},
	{"lwzx", X(3,4,6,23)}, {"lbzx", X(3,4,6,87)}, {"lhzx", X(3,4,6,279)}, {"lhax", X(3,4,6,343)},
	{"stwx", X(5,4,6,151)}, {"stbx", X(5,4,6,215)}, {"sthx", X(5,4,6,407)},
	{"lwbrx", X(3,4,6,534)}, {"stwbrx", X(5,4,6,662)}, {"lhbrx", X(3,4,6,790)}, {"sthbrx", X(5,4,6,918)},
	{"lbz+extsb", D(34,3,4,1), X(3,3,0,954)}, {"lbz0+extsb", D(34,3,4,0), X(3,3,0,954)},
	{"lbzx+extsb", X(3,4,6,87), X(3,3,0,954)},
	{"lmw26", D(46,26,4,0)}, {"lmw31", D(46,31,4,0)}, {"lmw14", D(46,14,4,0)},
	{"stmw26", D(47,26,4,0)}, {"stmw31", D(47,31,4,0)}, {"stmw14", D(47,14,4,0)},
	{"dcbz", X(0,4,6,1014)}, {"lwarx+stwcx", X(3,4,6,20), X(5,4,6,150) | 1},
	{"lfd", D(50,1,4,8)}, {"lfs", D(48,1,4,8)}, {"stfd", D(54,2,4,8)}, {"stfs", D(52,2,4,8)},
	{"lfdx", X(1,4,6,599)}, {"lfsx", X(1,4,6,535)}, {"stfdx", X(2,4,6,727)}, {"stfsx", X(2,4,6,663)},
	{"lvx", X(1,4,6,103)}, {"stvx", X(2,4,6,231)}, {"lvewx", X(1,4,6,71)}, {"stvewx", X(2,4,6,199)},
	{"lvebx", X(1,4,6,7)}, {"stvebx", X(2,4,6,135)}, {"lvehx", X(1,4,6,39)}, {"stvehx", X(2,4,6,167)},
	{"lswi", X(7,4,12,597)}, {"stswi", X(14,4,12,725)},
};

static const test_case register_cases[] = {
	{"add", X(3,5,7,266)}, {"subf", X(3,5,7,40)}, {"mullw", X(3,5,7,235)}, {"divwu", X(3,7,6,459)},
	{"and", X(5,3,7,28)}, {"xor", X(5,3,7,316)}, {"slw", X(5,3,6,24)}, {"srawi", X(5,3,5,824)},
	{"rlwinm", 21u << 26 | 5 << 21 | 3 << 16 | 7 << 11 | 4 << 6 | 27 << 1}, {"addic.", D(13,3,5,-1)},
	{"cmpw", X(0,5,7,0)}, {"add+cmpw", X(3,5,7,266), X(0,3,5,0)},
	{"fadd", FA(1,2,3,0,21)}, {"fsub", FA(1,2,3,0,20)}, {"fmul", FA(1,2,0,3,25)}, {"fmadd", FA(1,2,3,2,29)},
	{"fctiwz", FA(1,0,3,0,15)},
	{"vaddubm", V(1,2,3,0)}, {"vadduwm", V(1,2,3,128)}, {"vand", V(1,2,3,1028)}, {"vxor", V(1,2,3,1220)},
	{"vspltw", V(1,2,3,652)}, {"vmrghb", V(1,2,3,12)}, {"vsel", V(1,2,3,42 | 4 << 6)},
	{"vperm", V(1,2,3,43 | 4 << 6)}, {"vsldoi", V(1,2,3,44 | 5 << 6)},
};

struct state { uint32 r[32], cr; double f[4]; uint32 v[5][4]; uint8 mem[256]; };

// Runs the translated block without powerpc_cpu::execute(), which saves r15 itself and would hide that the JIT changed it.
// jit-test.sh reserves r15 in this file, so nothing else uses it.
static void run_block(test_cpu *cpu)
{
	powerpc_cpu::block_info *block = cpu->my_block_cache.find(CODE);
	if (block == NULL)
		_exit(EXIT_NO_BLOCK);
	uint8 *entry_point = block->entry_point;
	cpu->pc() = CODE;
#ifdef __x86_64__
	unsigned long r15;
	asm volatile ("movq $0x5a5a5a5a, %%r15" : : : "memory");
	cpu->codegen.execute(entry_point);
	asm volatile ("movq %%r15, %0" : "=r" (r15) : : "memory");
	if (r15 != 0x5a5a5a5a)
		_exit(EXIT_R15);
#else
	cpu->codegen.execute(entry_point);
#endif
}

static void run(test_cpu *cpu, uint32 base, state *s, bool block_only = false)
{
	for (int i = 0; i < 256; i++)
		vm_write_memory_1(base - 128 + i, (i * 37 + 129) & 255);
	for (int i = 0; i < 32; i++)
		cpu->r(i) = 0x81828300u + i * 0x01010101u;
	cpu->r(4) = base;
	cpu->r(6) = 16;
	cpu->f(0) = 0; cpu->f(1) = 0; cpu->f(2) = -1.5; cpu->f(3) = 3.25;
	for (int i = 0; i < 5; i++)
		for (int k = 0; k < 4; k++)
			cpu->v(i).w[k] = i < 2 ? 0 : 0xa1b2c3d4u * i + k * 0x01061107u;
	cpu->reset_flags();
	if (block_only)
		run_block(cpu);
	else
		cpu->execute(CODE);
	for (int i = 0; i < 32; i++)
		s->r[i] = cpu->r(i);
	s->cr = cpu->get_cr();
	for (int i = 0; i < 4; i++)
		s->f[i] = cpu->f(i);
	for (int i = 0; i < 5; i++)
		memcpy(s->v[i], &cpu->v(i), 16);
	for (int i = 0; i < 256; i++)
		s->mem[i] = vm_read_memory_1(base - 128 + i);
}

static int run_case(const test_case &t, uint32 base)
{
	vm_write_memory_4(CODE, t.op);
	vm_write_memory_4(CODE + 4, t.op2 ? t.op2 : RETURN_OPCODE);
	vm_write_memory_4(CODE + 8, RETURN_OPCODE);
	test_cpu *interpreter = new test_cpu, *jit = new test_cpu;
	jit->enable_jit();
	state expected, actual;
	memset(&expected, 0, sizeof(expected));
	memset(&actual, 0, sizeof(actual));
	run(interpreter, base, &expected);
	run(jit, base, &actual);	// translates the code
	run(jit, base, &actual);	// runs it from the cache
	if (memcmp(&expected, &actual, sizeof(expected)))
		return EXIT_MISMATCH;
	run(jit, base, &actual, true);
	return memcmp(&expected, &actual, sizeof(expected)) ? EXIT_MISMATCH : EXIT_OK;
}

static int cases, failed;

static void test(const test_case &t, uint32 base)
{
	cases++;
	pid_t pid = fork();
	if (pid < 0) { perror("fork"); exit(9); }
	if (pid == 0)
		_exit(run_case(t, base));
	int status;
	waitpid(pid, &status, 0);
	if (status == 0)
		return;
	failed++;
	const char *reason = "failed";
	if (WIFSIGNALED(status)) reason = strsignal(WTERMSIG(status));
	else if (WEXITSTATUS(status) == EXIT_MISMATCH) reason = "JIT and interpreter differ";
	else if (WEXITSTATUS(status) == EXIT_FAULT) reason = "unhandled memory access";
	else if (WEXITSTATUS(status) == EXIT_R15) reason = "r15 was not preserved";
	else if (WEXITSTATUS(status) == EXIT_NO_BLOCK) reason = "not translated";
	printf("FAILED %s at 0x%08x: %s\n", t.name, base, reason);
}

static bool is_translated(uint32 addr) { return vm_do_get_real_address(addr) != (uint8 *)(uintptr)addr; }

static void map_at(uint32 addr, size_t size, int flags, int fd)
{
	void *p = (void *)(uintptr)addr;
	if (mmap(p, size, PROT_READ | PROT_WRITE, flags | MAP_FIXED_NOREPLACE, fd, 0) != p) {
		fprintf(stderr, "cannot map 0x%08x: ", addr);
		perror(NULL);
		exit(9);
	}
}

int main()
{
	setbuf(stdout, NULL);
	vm_init();
	sigsegv_install_handler(on_segv);

	// RAM, and Kernel Data which is visible at two addresses
	map_at(0x10000000, 0x100000, MAP_PRIVATE | MAP_ANONYMOUS, -1);
	map_at(0x60000000, 0x100000, MAP_PRIVATE | MAP_ANONYMOUS, -1);
	FILE *kernel_data = tmpfile();
	if (!kernel_data || ftruncate(fileno(kernel_data), 0x2000) != 0) { perror("tmpfile"); return 9; }
	map_at(0x68ffe000, 0x2000, MAP_SHARED, fileno(kernel_data));
	map_at(0x5fffe000, 0x2000, MAP_SHARED, fileno(kernel_data));

	const uint32 bases[] = { 0x100, 0x2f00, 0x5fffe100, 0x68fff100, 0x10080000, 0x60080000 };
	bool page_zero = is_translated(0x100);
	for (uint32 base : bases) {
		if (base < 0x3000 && !page_zero)
			continue;	// needs real low memory, which the build has no access to
		for (const test_case &t : memory_cases)
			test(t, base);
	}
	for (const test_case &t : register_cases)
		test(t, 0x10080000);

	printf("JIT test: %d cases, %d failed (page zero %s)\n", cases, failed, page_zero ? "tested" : "not tested");
#ifdef EXPECT_PAGE_ZERO
	if (!page_zero) {
		printf("FAILED: this binary should not need low memory\n");
		return 1;
	}
#endif
	return failed != 0;
}
