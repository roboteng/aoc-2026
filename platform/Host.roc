## Internal hosted-effect boundary used by the platform.
##
## Applications should import `Stdout` and `Stderr` instead.
Host := [].{
	stdout_line! : Str => Try({}, [StdoutErr(Str)])
	stderr_line! : Str => Try({}, [StderrErr(Str)])
	env_var! : Str => Try(Str, [VarNotFound])
	file_read_utf8! : Str => Try(Str, [FileNotFound, FileErr(Str)])
	file_write_utf8! : Str, Str => Try({}, [FileErr(Str)])
	http_get! : Str, Str, Str => Try(Str, [HttpErr(Str)])
	http_post_form! : Str, Str, Str, Str => Try(Str, [HttpErr(Str)])
}
