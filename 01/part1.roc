app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.Stdout
import "input.txt" as full_input : Str

main! = |_args| {
	Stdout.line!(solve_1(full_input)?)?
	Ok({})
}

solve_1 : Str -> Try(Str, _)
solve_1 = |input|
	Ok(input)

expect {
	actual = solve_1("my answer")
	expected = Ok("my answer")
	dbg actual
	actual == expected
}
