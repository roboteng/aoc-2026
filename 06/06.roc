app [main!] { parser: "https://github.com/lukewilliamboswell/roc-parser/releases/download/7.0.0/AQYo9jyEyvvZDqbburZzjF2v1H2Ei1PSsipXYeQypWyh.tar.zst" }

import "input.txt" as input : Str
import parser.Parser

main! = |_args| {
	echo!(part2(input)?)
	echo!("\n")

	Ok({})
}

part1 : Str -> Try(U64, _)
part1 = |inpt| {
	pairs = all_pairs(inpt.trim())?

	add = |d, point| d.update(
		point,
		|v| match v {
			Ok(i) => Ok(i + 1)
			Err(_) => Ok(1)
		},
	)
	num_connections = pairs.fold(
		Dict.empty(),
		|acc, conn| {
			add(add(acc, conn.0), conn.1)
		},
	)
	corners = num_connections.to_list().keep_if(|(_, e)| e == 2)
	expect corners.len() == 4
	$distances_from_corners : Dict(U64, U64)
	var $distances_from_corners = Dict.from_list(corners.map(|(id, _n_conns)| (id, 0)))
	while $distances_from_corners.len() < num_connections.len() {
		for (a, b) in pairs {
			for (source, dest) in [(a, b), (b, a)] {
				match ($distances_from_corners.get(source), $distances_from_corners.get(dest)) {
					(Ok(dist_a), Err(_)) => {
						$distances_from_corners = $distances_from_corners.insert(dest, dist_a + 1)
					}

					(Ok(s), Ok(d)) => {
						new_path_length = s + 1
						if new_path_length < d {
							$distances_from_corners = $distances_from_corners.insert(dest, new_path_length)
						}
					}
					(Err(_), _) => {}
				}
			}
		}
	}
	max_node = max_by($distances_from_corners.to_list(), |a| a.1)
	dbg max_node
	max_node.map_ok(|a| a.0)
}

max_by : List(item), (item -> U64) -> Try(item, _)
max_by = |l, f| Ok(
	l.fold(
		l.first()?,
		|acc, item| {
			if f(acc) > f(item) {
				acc
			} else {
				item
			}
		},
	),
)

all_pairs : Str -> Try(List((U64, U64)), _)
all_pairs = |s| {
	entries = (input_parser).parse_str(s)?
	Ok(entries.join_map(|(a, bs)| bs.map(|b| (a.min(b), a.max(b)))))
}

part2 : Str -> Try(Str, _)
part2 = |inpt| {
	pairs = all_pairs(inpt.trim())?
	nodes = pairs.fold(Set.empty(), |set, item| set.insert(item.0).insert(item.1))
	$positions : Positions
	var $positions = {
		known: [(1, (47, 30)), (2, (29, 59)), (3, (56, 35))],
		many: [],
	}
	while $positions.known.len() != nodes.len() {
		for pair in pairs {
			for (source, dest) in [pair, (pair.1, pair.0)] {
				match (lookup($positions, source), lookup($positions, dest)) {
					(Ok(Known(x, y)), Err(_)) => {
						possible = Set.from_list(neighbors((x, y)))
						p = possible.difference(all_known_pos($positions))
						$positions = place($positions, dest, p)?
					}
					(Ok(Many(ps)), Err(_)) => {
						possible = Set.from_list(ps.to_list().join_map(neighbors))
						p = possible.difference(all_known_pos($positions))
						$positions = place($positions, dest, p)?
					}
					(Ok(Known(x, y)), Ok(Many(prev))) => {
						possible = Set.from_list(neighbors((x, y)))
						p = possible.intersection(prev).difference(all_known_pos($positions))
						$positions = place($positions, dest, p)?
					}
					(Ok(Many(sources)), Ok(Many(prev))) => {
						possible = Set.from_list(sources.to_list().join_map(neighbors))
						p = possible.intersection(prev).difference(all_known_pos($positions))
						$positions = place($positions, dest, p)?
					}

					(Err(_), _) | (Ok(_), Ok(Known(_, _)))
						=> {}
				}
			}
		}
	}
	match $positions.known.find_first(|d| d.0 == 2026) {
		Ok((_, (x, y))) => Ok("${x.to_str()},${y.to_str()}")
		_ as e => {
			dbg e
			crash "Problem"
		}
	}
}

Positions : {
	known : List((U64, (I64, I64))),
	many : List((U64, Set((I64, I64)))),
}

neighbors : (I64, I64) -> List((I64, I64))
neighbors = |(x, y)| [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]

lookup : Positions, U64 -> Try([Known(I64, I64), Many(Set((I64, I64)))], [NotFound])
lookup = |ps, id| match ps.known.find_first(|node| node.0 == id) {
	Ok((_, (x, y))) => Ok(Known(x, y))
	Err(_) =>
		match ps.many.find_first(|node| node.0 == id) {
			Ok((_, set)) => Ok(Many(set))
			Err(_) => Err(NotFound)
		}
}

## Remove any existing Many entry for `id`, then record `p` as either a
## Known position (one candidate) or a Many (several candidates).
place : Positions, U64, Set((I64, I64)) -> Try(Positions, _)
place = |ps, id, p| {
	many = ps.many.drop_if(|b| b.0 == id)
	match p.to_list() {
		[] => Err(CouldNotPlaceNode(id, ps))
		[pos] => Ok({ known: ps.known.append((id, pos)), many })
		_ => Ok({ known: ps.known, many: many.append((id, p)) })
	}
}

all_known_pos : Positions -> Set((I64, I64))
all_known_pos = |ps| Set.from_list(ps.known.map(|(_, pos)| pos))

input_parser : Parser(Parser.Utf8.Bytes, List((U64, List(U64))), _)
input_parser = Parser.sep_by_one_or_more(line, Parser.Utf8.codeunit('\n'))

line =
	Parser.const(|a| |bs| (a, bs))
		.keep(number)
		.skip(Parser.Utf8.codeunit('-'))
		.keep(Parser.sep_by_one_or_more(number, Parser.Utf8.codeunit(',')))

number =
	Parser.const(|n| n)
		.keep(Parser.Utf8.digits({}))

expect {
	(number).parse_str("12")? == 12
}
expect (line).parse_str("6-9,8")? == (6, [9, 8])
expect all_pairs("4-3,5")? == [(3, 4), (4, 5)]
