# syntax=docker/dockerfile:1
ARG BASE
FROM $BASE

# resolver-only diagnostics, no apt; each lookup prints its result and never aborts the build
# --security=insecure runs the step without the default seccomp profile (needs buildx --allow security.insecure)
RUN --security=insecure echo "== /etc/resolv.conf" && cat /etc/resolv.conf; \
	echo "== /etc/resolv.conf mount" && (grep ' /etc/resolv.conf ' /proc/mounts || echo "no mount entry"); \
	echo "== nsswitch hosts line" && (grep '^hosts' /etc/nsswitch.conf || echo "no hosts line"); \
	echo "== numeric/localhost (no DNS needed)"; \
	getent ahostsv4 localhost | head -1; getent hosts 1.1.1.1 | head -1; \
	for h in archive.debian.org deb.debian.org archive.ubuntu.com; do \
		for fam in ahostsv4 ahostsv6; do \
			out=$(getent "$fam" "$h" 2>&1) && echo "OK   $fam $h: $(echo "$out" | head -1)" || echo "FAIL $fam $h: exit $?"; \
		done; \
	done; \
	echo "== apt sources"; \
	cat /etc/apt/sources.list 2>/dev/null; \
	ls /etc/apt/sources.list.d/ 2>/dev/null && cat /etc/apt/sources.list.d/* 2>/dev/null; \
	true

RUN --security=insecure perl -MSocket -e 'socket(S,PF_INET,SOCK_DGRAM,getprotobyname("udp")) or die "socket: $!"; my $q=pack("n6",0x1234,0x0100,1,0,0,0).pack("C/a*","archive").pack("C/a*","debian").pack("C/a*","org")."\0".pack("n2",1,1); connect(S,sockaddr_in(53,inet_aton("1.1.1.1"))) or die "connect: $!"; send(S,$q,0) or die "send: $!"; my $r=""; eval { local $SIG{ALRM}=sub{die "timeout\n"}; alarm 3; recv(S,$r,512,0); alarm 0; }; print $@ ? "raw udp dns: $@" : "raw udp dns: ".length($r)." bytes rcode=".(unpack("C",substr($r,3,1))&15)."\n"; exit 0' || true
