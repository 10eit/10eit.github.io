require 'minitest/autorun'
require 'kramdown'
require 'kramdown-parser-gfm'

class MathRenderingTest < Minitest::Test
  ROOT = File.expand_path('..', __dir__)

  def render(source)
    Kramdown::Document.new(source, input: 'GFM', math_engine: 'mathjax', syntax_highlighter: nil).to_html
  end

  def post(name)
    source = File.read(File.join(ROOT, '_posts', name)).split(/^---\s*$\n?/, 3).last
    # Jekyll resolves these Liquid asset URLs before Markdown conversion.
    source.gsub(/\{\{\s*'([^']+)'\s*\|\s*relative_url\s*\}\}/, '\1')
  end

  def test_wend_paragraph_is_not_a_table_and_all_math_survives
    html = render(post('2026-09-03-wend-solver-cognitive-foraging.md'))
    refute_includes html, '<table'
    assert_equal 32, html.scan(/\\\(/).size
    assert_equal 2, html.scan(/\\\[/).size
    assert_equal 4, html.scan('<img ').size
    assert_includes html, '\(M\in\{0,1\}^{N\times N}\)'
    assert_includes html, '\(\vert P_k\vert =\ell_k\)'
    assert_includes html, '\begin{aligned}'
    refute_includes html, '$'
  end

  def test_quoted_display_math_keeps_tex_but_not_markdown_quote_markers
    html = render("> $$\n> L=\\{a\\in A:a<b\\}.\n> $$\n")
    assert_includes html, '<blockquote>'
    assert_includes html, '\[L=\{a\in A:a&lt;b\}.\]'
    refute_includes html, '&gt;'
  end

  def test_code_and_real_tables_still_work
    html = render("`$x$`\n\n| A | B |\n| --- | --- |\n| $$x$$ | $$y$$ |\n")
    assert_includes html, '<code>$x$</code>'
    assert_includes html, '<table>'
    assert_includes html, '<td>\(x\)</td>'
  end

  def test_other_math_posts_have_no_unparsed_dollars_or_accidental_tables
    Dir[File.join(ROOT, '_posts', '*.md')].each do |path|
      next unless File.read(path).include?('$$')
      html = render(post(File.basename(path)))
      assert_equal 0, html.count('$'), path
      expected_tables = {
        '2023-12-28-radiation.md' => 3,
        '2026-12-4-Loop.md' => 1
      }.fetch(File.basename(path), 0)
      assert_equal expected_tables, html.scan('<table').size, path
    end
  end

  def test_loop_inline_and_display_math_keep_their_tex_and_block_structure
    html = render(post('2026-12-4-Loop.md'))
    assert_equal 13, html.scan(/\\\(/).size
    assert_equal 1, html.scan(/\\\[/).size
    assert_includes html, '\(x_K=(f_K\circ\cdots\circ f_1)(x_0)\)'
    assert_includes html, '\(\Vert x_k - x_{k-1}\Vert / \Vert x_{k-1}\Vert\)'
    assert_match(%r{</p>\s*\\\[x_\{k\+1\}=f_\\theta\(x_k\),\\qquad x_K=f_\\theta\^\{\\,K\}\(x_0\)\.\s*\\\]\s*<p>}, html)
    refute_includes html, '$'
  end

  def test_loop_comparison_table_keeps_all_data_inside_a_scrollable_region
    html = render(post('2026-12-4-Loop.md'))
    assert_match(/<div class="table-scroll"[^>]*tabindex="0">\s*<table/, html)
    table = html[/<table\b.*?<\/table>/m]
    refute_nil table
    assert_includes table, 'class="comparison-table"'
    assert_includes table, 'aria-describedby="loop-table-note"'
    assert_equal 7, table.scan('<tr>').size
    assert_equal 36, table.scan(/<td\b/).size
    ['−22.4 ± 7.2', '−22.0 ± 6.8', '−5.9 ± 6.1'].each do |gap|
      assert_includes table, gap
    end
    assert_equal 5, html.scan('<img ').size
  end
end
