.POSIX:
.SUFFIXES:
HARE=hare
HAREFLAGS=

DESTDIR=
PREFIX=/usr/local
BINDIR=$(PREFIX)/bin

HARE_SOURCES != find . -name '*.ha'

all: powerlevel netspeed

powerlevel: $(HARE_SOURCES)
	$(HARE) build $(HAREFLAGS) -o powerlevel cmd/powerlevel/

powerlevel-release: $(HARE_SOURCES)
	$(HARE) build $(HAREFLAGS) -o powerlevel -R cmd/powerlevel/

netspeed: $(HARE_SOURCES)
	$(HARE) build $(HAREFLAGS) -o netspeed cmd/netspeed/

netspeed-release: $(HARE_SOURCES)
	$(HARE) build $(HAREFLAGS) -o netspeed -R cmd/netspeed/

check:
	$(HARE) test $(HAREFLAGS)

clean:
	rm -f netspeed powerlevel

install: powerlevel-release netspeed-release
	install -Dm755 powerlevel $(DESTDIR)$(BINDIR)/powerlevel
	install -Dm755 netspeed $(DESTDIR)$(BINDIR)/netspeed

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/{powerlevel,netstat}

.PHONY: all check clean install uninstall powerlevel-release netspeed-release
