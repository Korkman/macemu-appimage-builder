ARG BASE
FROM $BASE

# resolver-only diagnostics, no apt; each lookup prints its result and never aborts the build
RUN echo "== /etc/resolv.conf" && cat /etc/resolv.conf; \
	echo "== /etc/resolv.conf mount" && (grep ' /etc/resolv.conf ' /proc/mounts || echo "no mount entry"); \
	echo "== /etc/nsswitch.conf hosts line" && (grep '^hosts' /etc/nsswitch.conf || echo "no hosts line"); \
	for h in archive.debian.org deb.debian.org archive.ubuntu.com; do \
		for fam in getent-ahostsv4 getent-ahostsv6; do \
			out=$(getent "${fam#getent-}" "$h" 2>&1) && echo "OK   $fam $h: $(echo "$out" | head -1)" || echo "FAIL $fam $h: exit $?"; \
		done; \
	done; \
	echo "== apt sources"; \
	cat /etc/apt/sources.list 2>/dev/null; \
	ls /etc/apt/sources.list.d/ 2>/dev/null && cat /etc/apt/sources.list.d/* 2>/dev/null; \
	true
