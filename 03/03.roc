app [main!] {
	roc: "0.1.0",
}
import "input.txt" as input : Str

main! = |_args| {
	echo!(input |> parse()? |> solve2 |> U32.to_str)
	echo!("\n")
	Ok({})
}

Forest := {
	tree : List(List(Bool)),
}.{
	size = |forest| forest.tree.len()

	from_str : Str -> Try(Forest, _)
	from_str = |s| {
		l = s
			|> Str.trim
			|> Str.split_on("\n")
			|> List.map(
				|line| line
					|> Str.to_utf8
					|> List.map(|b| b == '#'),
			)
		if l.all(|row| row.len() == l.len()) {
			dbg l.len()
			dbg l.first().map_ok(List.len)
			Ok(Forest.({ tree: l }))
		} else {
			Err(NoForest)
		}
	}

	trees_at = |forest, start, side| {
		forest.tree_at(start.x, start.y) and
			forest.tree_at(start.x + side, start.y) and
				forest.tree_at(start.x, start.y + side) and
					forest.tree_at(start.x + side, start.y + side)
	}

	trees_at_offset = |forest, start, side, offset| {
		forest.tree_at(start.x + offset, start.y) and
			forest.tree_at(start.x + side, start.y + offset) and
				forest.tree_at(start.x, start.y + side - offset) and
					forest.tree_at(start.x + side - offset, start.y + side)
	}

	tree_at : Forest, U64, U64 -> Bool
	tree_at = |forest, x, y| forest.tree.get(y).map_ok(|row| row.get(x)) == Ok(Ok(True))
}

squares_for_size = |size| {
	var $squares = []
	var $x = 0
	while $x < size - 1 {
		var $y = 0
		while $y < size - 1 {
			biggest_size_length = U64.min(size - $x - 1, size - $y - 1)
			var $side_length = 1
			while $side_length <= biggest_size_length {
				$squares = $squares.append({ x: $x, y: $y, side: $side_length })
				$side_length = $side_length + 1
			}
			$y = $y + 1
		}
		$x = $x + 1
	}
	$squares
}

parse = Forest.from_str

solve : Forest -> U32
solve = |forest| {
	squares_for_size(forest.size()).map(
		|sq| if forest.trees_at(sq, sq.side) {
			1
		} else {
			0
		},
	).sum()
}

solve2 : Forest -> U32
solve2 = |forest| {
	squares_for_size(forest.size())
		.join_map(
			|sq| List.repeat(sq, sq.side)
				.map_with_index(|asq, i| ({ x: asq.x, y: asq.y, side: asq.side, offset: i + 1 })),
		)
		.map(
			|sq| if forest.trees_at_offset(sq, sq.side, sq.offset) {
				1
			} else {
				0
			},
		)
		.sum()
}

case = |sample, expected| {
	actual = sample |> parse |> Try.map_ok(solve)
	if actual != Ok(expected) {
		dbg { actual, expected }
	}
	actual == Ok(expected)
}

expect {
	sample =
		\\#...#
		\\.....
		\\.....
		\\.....
		\\#...#
	case(sample, 1)
}
