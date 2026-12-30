///|
test "lexer handles CRLF, padded decimal codes, exponent, handles and significant spaces" {
  let lex = @moon_dxf.Lexer::new(
    "\uFEFF 070\r\n -4  \r\n10\n 1.25e2\n1\n  hello  \t\n5\n00FF\n1\n\n",
  )
  assert_true(lex.next() is Some({ code: 70, value: Integer(-4), line: 1, }))
  assert_true(lex.next() is Some({ code: 10, value: Real(125.0), line: 3, }))
  assert_true(lex.next() is Some({ value: Str("  hello"), .. }))
  assert_true(lex.next() is Some({ value: Str("00FF"), .. }))
  assert_true(lex.next() is Some({ value: Str(""), .. }))
  assert_true(lex.next() is None)
}

///|
test "a bad later pair does not block a valid earlier pair" {
  let lex = @moon_dxf.Lexer::from_lines("160\n5000000000\n20\noops".split("\n"))
  assert_true(lex.next() is Some({ value: Long(5000000000L), .. }))
  let err = Ok(lex.next()) catch { e => Err(e) }
  assert_true(
    err is Err(@moon_dxf.InvalidDxf(4, "group 20: expected real, got 'oops'")),
  )
}

///|
test "bad codes, missing values, non-finite values and broken integers are errors" {
  for input in ["X\n1", "-1\n0", "1\n", "70\n3.5", "40\nNaN", "40\n1e999"] {
    let result = Ok(@moon_dxf.Lexer::new(input).next()) catch { e => Err(e) }
    assert_true(result is Err(_))
  }
}
