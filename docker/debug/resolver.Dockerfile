ARG BASE
FROM $BASE

# resolver-only diagnostics, no apt; each lookup prints its result and never aborts the build
RUN echo "== /etc/resolv.conf (original)" && cat /etc/resolv.conf; \
	echo "== /etc/nsswitch.conf hosts line" && (grep '^hosts' /etc/nsswitch.conf || echo "no hosts line"); \
	echo "== libnss_dns modules" && (ls /lib/*-linux-gnu/libnss_dns* /usr/lib/*-linux-gnu/libnss_dns* 2>&1 || true); \
	cp /etc/resolv.conf /tmp/resolv.orig; \
	for ns in original 1.1.1.1 8.8.8.8; do \
		if [ "$ns" != original ]; then printf 'nameserver %s\n' "$ns" > /etc/resolv.conf; fi; \
		echo "== resolver: $ns"; \
		for h in archive.debian.org deb.debian.org archive.ubuntu.com; do \
			getent ahosts "$h" | head -1 || echo "FAILED $h (exit $?)"; \
		done; \
	done; \
	cp /tmp/resolv.orig /etc/resolv.conf; \
	echo "== apt sources"; \
	cat /etc/apt/sources.list 2>/dev/null; \
	ls /etc/apt/sources.list.d/ 2>/dev/null && cat /etc/apt/sources.list.d/* 2>/dev/null; \
	true
