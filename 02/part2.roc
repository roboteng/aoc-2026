app [main!] {
	roc: "0.1.0",
}
import "input.txt" as input : Str

main! = |_args| {
	c = input.trim().iter_utf8().fold(0, |acc, _| acc + 1)
	echo!(((c - 4) * 6 + 5 + 5 + 4 + 5).to_str())
	Ok({})
}
