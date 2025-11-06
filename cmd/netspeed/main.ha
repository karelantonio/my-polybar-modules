use fmt;
use fs;
use log;
use os;
use strconv;
use time;
use unix::signal;
use internal::{sysfs_read_utf8_line};


// Stats for the given interface (the string is the name of one of the subdirs
// in /sys/class/net), returns the (received bytes, transferred bytes)
fn stats(iface: str) ((i64,i64)|void) = {
	def BUFSZ = 100;

	let rxbuf: [BUFSZ]u8 = [0...];
	let txbuf: [BUFSZ]u8 = [0...];

	// Safety: panic when no memory, because we are in an irrecoverable
	// state
	let rxname = fmt::bsprintf(rxbuf, "/sys/class/net/{}/statistics/rx_bytes", iface)!;
	let txname = fmt::bsprintf(txbuf, "/sys/class/net/{}/statistics/tx_bytes", iface)!;

	// Read those files
	let rxline = match(sysfs_read_utf8_line(rxname)){
	case let line: str => yield line;
	case => return;
	};
	defer free(rxline);

	let txline = match(sysfs_read_utf8_line(txname)){
	case let line: str => yield line;
	case => return;
	};
	defer free(txline);

	// Convert to integers
	let rx = match(strconv::stoi64(rxline)){
	case let val: i64 => yield val;
	case => {
		log::println("File", rxname, "contains invalid data");
		return;
	};
	};
	let tx = match(strconv::stoi64(txline)){
	case let val: i64 => yield val;
	case => {
		log::println("File", txname, "contains invalid data");
		return;
	};
	};

	return (rx, tx);
};

// Get the total bytes received and transferred from all the interfaces
fn netstat() (i64,i64) = {
	// Get an iterator for that directory
	let iter = match(os::iter("/sys/class/net")){
	case let iter: *fs::iterator => yield iter;
	case let err: fs::error => {
		log::printfln(
			"Warning: unknown error while trying to iterate over /sys/class/net:",
			fs::strerror(err));
		return (0, 0);
	};
	case => {
		log::println("Unknown error happened on os::iter(\"/sys/class/net\")");
		return (0, 0);
	};
	};
	defer fs::finish(iter);

	// Accumulate
	let (rx, tx) = (0i64, 0i64);

	// Iterate over each entry
	for(let entry => fs::next(iter)){
		let as_dirent = match(entry){
		case let de: fs::dirent => yield de;
		case => continue; // Should we log?
		};

		// Get the stats
		match(stats(as_dirent.name)){
		case let tpl: (i64,i64) => {
			// Accumulate
			rx += tpl.0;
			tx += tpl.1;
		};
		case => continue; // Some error
		};
	};

	return (rx, tx);
};


let not_ctrlc: bool = true;

fn handle_ctrlc(sig: signal::sig, info: *signal::siginfo, ucontext: *opaque) void = {
	log::println("Ctrl-C received, aborting");
	not_ctrlc = false;
};

export fn main() void = {
	// Handle ctrl-c
	let _ignored = signal::handle(signal::sig::INT, &handle_ctrlc);

	// Last amount of bytes received (accummulated)
	let last_rx: i64 = 0;
	// Last amount of bytes transferred (accummulated)
	let last_tx: i64 = 0;

	for(not_ctrlc) {
		let (rx, tx) = netstat();

		if(rx<last_rx){
			last_rx = rx;
		};
		if(tx<last_tx){
			last_tx = tx;
		};

		let rx_kib = (rx - last_rx):f32/1024.0;
		let tx_kib = (tx - last_tx):f32/1024.0;

		fmt::printfln(" {:.2f}  {:.2f}", tx_kib, rx_kib)!;

		last_rx = rx;
		last_tx = tx;

		time::sleep(time::SECOND);
	};

	return;
};
