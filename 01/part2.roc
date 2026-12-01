app [solution] { pf: platform "../platform/main.roc" }

solution = { year: 2026, day: 1, part: Two, parse, solve }

parse : Str -> Try(List(Str), [EmptyInput])
parse = |raw| {
	lines = raw.trim().split_on("\n")
	if raw.trim().is_empty() Err(EmptyInput) else Ok(lines)
}

solve : List(Str) -> Try(Str, [NotImplemented])
solve = |lines|
	Ok(lines.len().to_str())

expect parse("") == Err(EmptyInput)
expect solve(["a", "b"]) == Ok("2")
