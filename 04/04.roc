import "input.txt" as input : Str

main! = |_args| {
	echo!(part2(input))
	Ok({})
}

parse : Str -> List(List(_))
parse = |s| s.trim().split_on("\n").map(parse_code)

parse_code : Str -> List(_)
parse_code = |c| c.to_utf8() |> List.map(parse_letter)

parse_letter = |l| match l {
	'r' => Known(Red)
	'o' => Known(Orange)
	'y' => Known(Yellow)
	'g' => Known(Green)
	'b' => Known(Blue)
	'v' => Known(Violet)
	'?' => Unknown
	_ => crash "unknown: ${l.to_str()}"
}

stride_matches : List(_) -> Bool
stride_matches = |column| column.fold(
	(Unknown, True),
	|acc, item| {
		if acc.1 {
			match (acc.0, item) {
				(Unknown, c) | (c, Unknown) => (c, True)
				(Known(a), Known(i)) if a == i => (Known(a), True)
				_ => (Unknown, False)
			}
		} else {
			acc
		}
	},
).1

to_strides : List(a), _ -> List(List(a))
to_strides = |barcode, stride| barcode.fold_with_index(
	List.repeat([], stride),
	|acc, item, i| {
		column = i % stride
		acc.update(column, |l| l.append(item)) ?? crash "out of bounds"
	},
)

min_instructions : List(_) -> U64
min_instructions = |barcode| {
	for c in 1..=(barcode.len()) {
		columns = to_strides(barcode, c)
		if columns.all(|col| stride_matches(col)) {
			return c
		}
	}
	barcode.len()
}

part1 : Str -> Str
part1 = |s| s |> parse |> List.map(min_instructions) |> List.sum |> U64.to_str

part2 = |s| s |> parse |> List.join |> min_instructions |> U64.to_str

expect "rgbrgbrgbr" |> parse_code |> min_instructions == 3
expect "?rv" |> parse_code |> min_instructions == 2
expect "o??v???y" |> parse_code |> min_instructions == 5
expect "??bg?v??" |> parse_code |> min_instructions == 4
expect "??b?????" |> parse_code |> min_instructions == 1
expect "???" |> parse_code |> min_instructions == 1
