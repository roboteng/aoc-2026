## An Advent of Code platform.
##
## An app provides a `solution` record. The platform fetches (and caches) the
## puzzle input, runs `parse` then `solve`, prints the answer, and with
## `--submit` posts it to adventofcode.com.
##
## Authentication uses the `AOC_COOKIE` environment variable (the session
## cookie value only). Inputs are cached at `<DD>/input.txt` relative to the
## current directory.
platform ""
	requires {
		[Input : input] for solution : {
			year : U16,
			day : U8,
			part : [One, Two],
			parse : Str -> Try(input, [..]),
			solve : input -> Try(Str, [..]),
		}
	}
	exposes [Stdout, Stderr]
	packages {}
	provides { "roc_main": main_for_host! }
	hosted {
		"roc_env_var": Host.env_var!,
		"roc_file_read_utf8": Host.file_read_utf8!,
		"roc_file_write_utf8": Host.file_write_utf8!,
		"roc_http_get": Host.http_get!,
		"roc_http_post_form": Host.http_post_form!,
		"roc_stderr_line": Host.stderr_line!,
		"roc_stdout_line": Host.stdout_line!,
	}
	targets: {
		inputs_dir: "targets/",
		x64mac: { inputs: ["libhost.a", app] },
		arm64mac: { inputs: ["libhost.a", app] },
	}

import Stdout
import Stderr
import Host

main_for_host! : List(Str) => I32
main_for_host! = |args| {
	submit = args.contains("--submit")
	match run!(submit) {
		Ok({}) => 0
		Err(err) => {
			_ = Stderr.line!(describe_error(err))
			1
		}
	}
}

run! = |submit| {
	day_label = pad_day(solution.day)
	year_label = solution.year.to_str()
	part_label = part_number(solution.part)
	base_url = "https://adventofcode.com/${year_label}/day/${solution.day.to_str()}"
	input_path = "${day_label}/input.txt"
	user_agent = build_user_agent!()

	raw = load_input!(input_path, "${base_url}/input", user_agent)?

	parsed = match (solution.parse)(raw) {
		Ok(value) => value
		Err(err) => return Err(ParseFailed(Str.inspect(err)))
	}
	answer = match (solution.solve)(parsed) {
		Ok(value) => value
		Err(err) => return Err(SolveFailed(Str.inspect(err)))
	}

	_ = Stdout.line!("${year_label} day ${day_label} part ${part_label}: ${answer}")

	if submit {
		cookie = read_cookie!()?
		body = "level=${part_label}&answer=${url_encode(answer)}"
		response = Host.http_post_form!("${base_url}/answer", cookie, user_agent, body)
			.map_err(|HttpErr(msg)| SubmitFailed(msg))?
		_ = Stdout.line!(article_text(response))
		Ok({})
	} else {
		Ok({})
	}
}

## Read the cached input, or download it and write the cache.
load_input! = |path, url, user_agent|
	match Host.file_read_utf8!(path) {
		Ok(contents) => Ok(contents)
		Err(FileErr(msg)) => Err(InputReadFailed(path, msg))
		Err(FileNotFound) => {
			cookie = read_cookie!()?
			_ = Stderr.line!("Downloading ${url} -> ${path}")
			contents = Host.http_get!(url, cookie, user_agent)
				.map_err(|HttpErr(msg)| DownloadFailed(msg))?
			match Host.file_write_utf8!(path, contents) {
				Ok({}) => {}
				Err(FileErr(msg)) => {
					_ = Stderr.line!("Warning: could not cache input at ${path}: ${msg}")
					{}
				}
			}
			Ok(contents)
		}
	}

read_cookie! = ||
	match Host.env_var!("AOC_COOKIE") {
		Ok(cookie) => if cookie.trim().is_empty() Err(MissingCookie) else Ok(cookie.trim())
		Err(VarNotFound) => Err(MissingCookie)
	}

build_user_agent! = || {
	base = "tws-aoc-roc-platform"
	match Host.env_var!("AOC_USER_AGENT") {
		Ok(extra) => if extra.trim().is_empty() base else "${base} ${extra.trim()}"
		Err(VarNotFound) => base
	}
}

describe_error = |err|
	match err {
		MissingCookie => "AOC_COOKIE is not set. Set it to the value of your adventofcode.com `session` cookie."
		InputReadFailed(path, msg) => "Could not read ${path}: ${msg}"
		DownloadFailed(msg) => "Could not download input: ${msg}"
		ParseFailed(msg) => "parse failed: ${msg}"
		SolveFailed(msg) => "solve failed: ${msg}"
		SubmitFailed(msg) => "Could not submit answer: ${msg}"
	}

part_number = |part|
	match part {
		One => "1"
		Two => "2"
	}

pad_day : U8 -> Str
pad_day = |day| if day < 10 "0${day.to_str()}" else day.to_str()

## Percent-encode everything except unreserved characters.
url_encode : Str -> Str
url_encode = |text| {
	hex = "0123456789ABCDEF".to_utf8()
	var $out = []
	for byte in text.to_utf8() {
		unreserved =
			(byte >= 'a' and byte <= 'z')
			or (byte >= 'A' and byte <= 'Z')
			or (byte >= '0' and byte <= '9')
			or byte == '-'
			or byte == '_'
			or byte == '.'
			or byte == '~'
		if unreserved {
			$out = $out.append(byte)
		} else {
			hi = hex.get((byte // 16).to_u64()) ?? '0'
			lo = hex.get((byte % 16).to_u64()) ?? '0'
			$out = $out.concat(['%', hi, lo])
		}
	}
	Str.from_utf8_lossy($out)
}

## Pull the human-readable message out of AoC's answer page.
article_text : Str -> Str
article_text = |html| {
	inner = match html.split_first("<article>") {
		Ok({ before: _, after }) =>
			match after.split_first("</article>") {
				Ok({ before, after: _ }) => before
				Err(NotFound) => after
			}
		Err(NotFound) => html
	}
	strip_tags(inner).trim()
}

strip_tags : Str -> Str
strip_tags = |html| {
	var $out = []
	var $in_tag = Bool.False
	for byte in html.to_utf8() {
		if byte == '<' {
			$in_tag = Bool.True
		} else if byte == '>' {
			$in_tag = Bool.False
		} else if !$in_tag {
			$out = $out.append(byte)
		}
	}
	Str.from_utf8_lossy($out)
}

expect pad_day(1) == "01"
expect pad_day(25) == "25"
expect url_encode("a b+c") == "a%20b%2Bc"
expect article_text("<html><article><p>That's the <em>right</em> answer!</p></article></html>") == "That's the right answer!"
