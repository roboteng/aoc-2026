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
	var $positions = [(1, Known(47, 30)), (2, Known(29, 59)), (3, Known(56, 35))]
	while all_known_pos($positions).len() != nodes.len() {
		for pair in pairs {
			for (source, dest) in [pair, (pair.1, pair.0)] {
				match (
					$positions.find_first(|node| node.0 == source),
					$positions.find_first(|node| node.0 == dest),
				) {
					(Ok((_, Known(x, y))), Err(_)) => {
						possible = Set.from_list([(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)])
						p = possible.difference(all_known_pos($positions))
						match p.to_list() {
							[] => return Err(CouldNotPlaceNode(dest, $positions))
							[(x_, y_)] => {
								$positions = $positions.append((dest, Known(x_, y_)))
							}
							_ => {
								$positions = $positions.append((dest, Many(p)))
							}
						}
					}
					(Ok((_, Many(ps))), Err(_)) => {
						possible = Set.from_list(ps.to_list().join_map(|(x, y)| [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]))
						p = possible.difference(all_known_pos($positions))
						match p.to_list() {
							[] => return Err(CouldNotPlaceNode(dest, $positions))
							[(x_, y_)] => {
								$positions = $positions.append((dest, Known(x_, y_)))
							}
							_ => {
								$positions = $positions.append((dest, Many(p)))
							}
						}
					}
					(Ok((_, Known(x, y))), Ok((_, Many(prev)))) => {
						possible = Set.from_list([(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)])
						p = possible.intersection(prev).difference(all_known_pos($positions))
						$positions = $positions.drop_if(|b| b.0 == dest)

						match p.to_list() {
							[] => return Err(CouldNotPlaceNode(dest, $positions))
							[(x_, y_)] => {
								$positions = $positions.append((dest, Known(x_, y_)))
							}
							_ => {
								$positions = $positions.append((dest, Many(p)))
							}
						}
					}
					(Ok((_, Many(sources))), Ok((_, Many(prev)))) => {
						possible = Set.from_list(sources.to_list().join_map(|(x, y)| [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]))
						p = possible.intersection(prev).difference(all_known_pos($positions))
						$positions = $positions.drop_if(|b| b.0 == dest)

						match p.to_list() {
							[] => return Err(CouldNotPlaceNode(dest, $positions))
							[(x_, y_)] => {
								$positions = $positions.append((dest, Known(x_, y_)))
							}
							_ => {
								$positions = $positions.append((dest, Many(p)))
							}
						}
					}

					(Err(_), _) | (Ok((_, _)), Ok((_, Known(_, _))))
						=> {}
				}
			}
		}
	}
	match $positions.find_first(|d| d.0 == 2026) {
		Ok((_, Known(x, y))) => Ok("${x.to_str()},${y.to_str()}")
		_ as e => {
			dbg e
			crash "Problem"
		}
	}
}

Positions : List((U64, [Known(I64, I64), Many(Set((I64, I64)))]))

all_known_pos : Positions -> Set((I64, I64))
all_known_pos = |ps| ps.fold(
	Set.empty(),
	|acc, item| match item.1 {
		Known(x, y) => acc.insert((x, y))
		_ => acc
	},
)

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
