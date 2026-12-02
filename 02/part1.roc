app [main!] {
	roc: "0.1.0",
}
import "input.txt" as input : Str

main! = |_args| {
	echo!("hello world\n")
	echo!(
		input
			.trim()
			.iter_utf8()
			.map(parse)
			.fold((Red, 0), |acc, curr| (curr, step(acc.0, curr) + acc.1)).1.to_str(),
	)
	Ok({})
}

to_int = |c| match c {
	Red => 0
	Orange => 1
	Yellow => 2
	Green => 3
	Blue => 4
	Violet => 5
}

parse = |l| match l {
	'r' => Red
	'o' => Orange
	'y' => Yellow
	'g' => Green
	'b' => Blue
	'v' => Violet
	_ => crash "unknown: ${l.to_str()}"
}

step = |curr, next| match (to_int(next) - to_int(curr) + 6) % 6 {
	0 => 6
	_ as i => i
}

expect step(Red, Red) == 6
expect step(Red, Orange) == 1
expect step(Red, Yellow) == 2
expect step(Yellow, Yellow) == 6
expect step(Yellow, Orange) == 5
