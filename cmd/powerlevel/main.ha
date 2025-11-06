use fmt;
use log;
use strconv;
use strings;
use time;
use unix::signal;

use internal::{sysfs_read_utf8_line};

fn read_bat_capacity(num: u32) (u32|void) = {
	def BUFSZ: size = 64;

	// The buffer where to store the path
	let pathbuf: [BUFSZ]u8 = [0u8...];
	let readbuf: [BUFSZ]u8 = [0u8...];
	// Safety: shouldnt happen any error, in order to the path be too long the
	// `num` variable should be 64-38=26 digits long, but thats just not possible
	// in a 32-bit integer
	let path = fmt::bsprintf(pathbuf: []u8, "/sys/class/power_supply/BAT{}/capacity", num)!;

	// Read and decode the first line of the file
	let as_str = match(sysfs_read_utf8_line(path)){
	case let dec: str => yield dec;
	case => return; // An error ocurred
	};
	defer free(as_str);

	// Convert to integer
	let num = match(strconv::stou32(strings::trim(as_str))) {
	case let num: u32 => yield num;
	case => {
		log::println("The content of the file (", as_str, ") does not look like a valid integer");
		return; // invalid, overflow or something else
	};
	};

	return if(num<0 || num>100){
		//log::println("WARNING: The percentage in battery", path, "(", num, ") does not seem to be in the range [0..100]");
		//yield;
		if(num<0){
			return 0;
		}else if(num>100){
			return 100;
		};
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
