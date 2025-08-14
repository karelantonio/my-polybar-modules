use bufio;
use errors;
use io;
use log;
use os;
use strings;

// Read a line from the given sysfs file, the result bytes must be freed by the
// caller (takes ownership). Panics if cannot close the file after opened
export fn sysfs_read_line(path: str) ([]u8|void) = {
	// Open the file
	let fd = match(os::open(path)) {
	case let s: io::file => yield s;
	case errors::noentry => return; // Not found
	case => {
		log::println("Error opening the file:", path);
		return;
	};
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
	return line;
};

// Read a line and decode as utf-8, the result must be freed by the user (takes
// ownership). Panics if nomem received or cannot close the file after opened.
export fn sysfs_read_utf8_line(path: str) (str|void) = {
	// Read the first line as bytes
	let line = match(sysfs_read_line(path)){
	case let bs: []u8 => yield bs;
	case => return;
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

	return strings::dup(as_str)!;
};
