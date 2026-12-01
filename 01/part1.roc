app [solution] { pf: platform "../platform/main.roc" }

solution = { year: 2026, day: 1, part: One, parse, solve }

parse : Str -> Try(List(U16), _)
parse = |raw| {
	lines = raw.trim().split_on("\n")
	l = lines.map(U16.from_str)
	l.fold(
		Ok([]),
		|acc, item| match (acc, item) {
			(Ok(a), Ok(i)) => Ok(a.append(i))
			(Err(e), _) => Err(e)
			(_, Err(e)) => Err(BadNumberParsing(e))
			_ => Err(BadInput)
		},
	)
}

solve : List(U16) -> Try(Str, _)
solve = |numbers| {
	sorted : List((U16, U16))
	sorted = numbers.fold(
		Dict.empty(),
		|acc, item| acc.update(
			item,
			|old| match old {
				Ok(old_count) => Ok(old_count + 1)
				Err(_) => Ok(1)
			},
		),
	).to_list().sort_by(|(_, v)| v)
	dbg sorted
	match sorted.map(|(k, _)| k) {
		[.., a, b, c] => Ok((a.to_u64() * b.to_u64() * c.to_u64()).to_str())
		_ => Err(NotEnoughNumbers)
	}
}

expect parse("") == Ok([])
expect solve([1, 2]) == Err(NotEnoughNumbers)
expect solve([1, 2, 3]) == Ok("6")
