use bufio;
use bytes;
use errors;
use fmt;
use io;
use log;
use os;
use strconv;
use strings;
use time;
use unix::signal;

fn read_bat_capacity(num: u32) (u32|void) = {
	def BUFSZ: size = 64;

	// The buffer where to store the path
	let pathbuf: [BUFSZ]u8 = [0u8...];
	let readbuf: [BUFSZ]u8 = [0u8...];
	// Safety: shouldnt happen any error, in order to the path be too long the
	// `num` variable should be 64-38=26 digits long, but thats just not possible
	// in a 32-bit integer
	let path = fmt::bsprintf(pathbuf: []u8, "/sys/class/power_supply/BAT{}/capacity", num)!;

	// Open the file /sys/class/power_supply/BAT{num}/energy_now
	let fd = match(os::open(path)) {
	case let s: io::file => yield s;
	case errors::noentry => return; // Not found
	case => {
		log::println("Error opening the file:", path);
		return;
	}; // The bat file does not exists
	};
	defer io::close(fd)!; // Safety: if we cannot close the file we are in an invalid state

	// Read a line from the file
	let line = match(bufio::read_line(fd)){
	case let line: []u8 => yield line;
	case => {
		log::println("Error reading a line from:", path);
		return; // No data, error ocurred or something weird is happening,
			// in any case we are in an invalid state
	};
	};
	defer free(line);

	// Cast to string
	let as_str = match(strings::fromutf8(line)){
	case let decoded: str => yield decoded;
	case => {
		log::println("The content of the file", path, "dont seem to be valid utf-8");
		return; // Invalid utf-8
	};
	};
	
	// Convert to integer
	let num = match(strconv::stou32(strings::trim(as_str))) {
	case let num: u32 => yield num;
	case => {
		log::println("The content of the file (", as_str, ") does not look like a valid integer");
		return; // invalid, overflow or something else
	};
	};

	return if(num<0 || num>100){
		log::println("The percentage in battery", path, "(", num, ") does not seem to be in the range [0..100]");
		yield;
	}else{
		yield num;
	};
};


let not_ctrlc: bool = true;


fn handle_ctrlc(sig: signal::sig, info: *signal::siginfo, ucontext: *opaque) void = {
	log::println("Ctrl-C received, aborting");
	not_ctrlc = false;
};


const levels_chars: []rune = [
	//0, 10,  20,  30,  40,  50,  60,  70,  80,  90,  100
	'󰂎', '󰁺', '󰁻', '󰁼', '󰁽', '󰁾', '󰁿', '󰂀', '󰂁', '󰂂', '󰁹'
];

export fn main() void = {
	const MAX_BAT: u32 = 5;

	// Handle ctrl-c pressed
	signal::handle(signal::sig::INT, &handle_ctrlc);

	// Read the power level and sleep 1 second, until
	// ctrl-c pressed
	for(not_ctrlc) {
		// Read up to 5 batteries
		for(let i: u32 = 0; i<MAX_BAT; i+=1){
			match(read_bat_capacity(i)){
			case let perc: u32 => {
				if(i!=0){
					fmt::print(' ')!;
				};
				// Safety: if we error while writing we are in an
				// invalid state and is ok to panic
				fmt::printf("{} {}", levels_chars[perc/10], perc)!;
			};
			case => break;
			};
		};
		fmt::println()!;
		time::sleep(time::SECOND);
	};

	return;
};
