ARG BASE
FROM $BASE

# resolver-only diagnostics, no apt; each lookup prints its result and never aborts the build
RUN echo "== /etc/resolv.conf" && cat /etc/resolv.conf; \
	for h in archive.debian.org deb.debian.org archive.ubuntu.com ports.ubuntu.com; do \
		echo "== getent ahosts $h"; \
		getent ahosts "$h" || echo "FAILED (exit $?)"; \
	done; \
	echo "== apt sources"; \
	cat /etc/apt/sources.list 2>/dev/null; \
	ls /etc/apt/sources.list.d/ 2>/dev/null && cat /etc/apt/sources.list.d/* 2>/dev/null; \
	true
