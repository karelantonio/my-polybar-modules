.PHONY: install clean debug all powerlevel powerlevel-debug netspeed netspeed-debug

all: powerlevel netspeed


install: powerlevel netspeed
	sudo cp powerlevel netspeed /usr/local/bin

powerlevel:
	hare build -R -o $@ cmd/powerlevel

powerlevel-debug:
	hare build -o $@ cmd/powerlevel

netspeed:
	hare build -R -o $@ cmd/netspeed

netspeed-debug:
	hare build -o $@ cmd/netspeed

clean:
	rm -f powerlevel netspeed powerlevel-debug netspeed-debug
