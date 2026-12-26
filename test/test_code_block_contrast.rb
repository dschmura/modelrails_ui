# frozen_string_literal: true

require "test_helper"

# Every color `code_block` gives a word is at least 7:1 on the block's background, in both themes.
class TestCodeBlockContrast < Minitest::Test
  AAA = 7.0
  TEMPLATES = File.expand_path("../lib/generators/modelrails_ui", __dir__)

  # Tailwind v4's palette, for the shades these tokens point at.
  TAILWIND = {
    "sky-200" => [0.901, 0.058, 230.902], "sky-900" => [0.391, 0.090, 240.876],
    "indigo-200" => [0.870, 0.065, 274.039], "indigo-800" => [0.398, 0.195, 277.366],
    "slate-100" => [0.968, 0.007, 247.896], "slate-300" => [0.869, 0.022, 252.894],
    "slate-700" => [0.372, 0.044, 257.287], "slate-800" => [0.279, 0.041, 260.031], "slate-900" => [0.208, 0.042, 265.755],
    "slate-950" => [0.129, 0.042, 264.695]
  }.freeze

  def css = @css ||= File.read(File.join(TEMPLATES, "install/templates/modelrails_ui.css"))

  def template = @template ||= File.read(File.join(TEMPLATES, "add/templates/code_block/code_block_component.rb.tt"))

  def declared(name, theme)
    blocks = css.scan(/^#{Regexp.escape(theme)} \{.*?^\}/m).join("\n")
    blocks.scan(/^\s*#{Regexp.escape(name)}:\s*([^;]+);/).flatten.last || flunk("#{name} is not in #{theme}")
  end

  def oklch(token, theme)
    value = declared("--color-#{token}", theme)
    return [$1.to_f / 100, $2.to_f, $3.to_f] if value =~ /\Aoklch\(([\d.]+)% ([\d.]+) ([\d.]+)\)\z/

    TAILWIND.fetch(declared(value[/--[\w-]+/], ":root")[/--color-([\w-]+)/, 1])
  end

  def luminance(l, c, h)
    a, b = c * Math.cos(h * Math::PI / 180), c * Math.sin(h * Math::PI / 180)
    long = (l + 0.3963377774 * a + 0.2158037573 * b)**3
    medium = (l - 0.1055613458 * a - 0.0638541728 * b)**3
    short = (l - 0.0894841775 * a - 1.2914855480 * b)**3
    red = 4.0767416621 * long - 3.3077115913 * medium + 0.2309699292 * short
    green = -1.2684380046 * long + 2.6097574011 * medium - 0.3413193965 * short
    blue = -0.0041960863 * long - 0.7034186147 * medium + 1.7076147010 * short
    0.2126 * red.clamp(0, 1) + 0.7152 * green.clamp(0, 1) + 0.0722 * blue.clamp(0, 1)
  end

  def contrast(one, two)
    darker, lighter = [luminance(*one), luminance(*two)].minmax
    (lighter + 0.05) / (darker + 0.05)
  end

  # The title, the Copy button and the two messages.
  def header_colors
    classes = template.sub(/^ +STYLES = \{.*?\}\.freeze/m, "") + css[/^  \.btn-secondary \{.*?\}/m]
    classes.scan(/(?<![\w:-])text-([a-z-]+)/).flatten.uniq - %w[xs sm]
  end

  def test_every_color_above_the_code_is_at_least_seven_to_one
    assert_includes template[/^ +BASE = .*/], "bg-surface-raised"
    assert_operator header_colors.size, :>=, 2, "the colors were not found in the template"
    [":root", ".dark"].product(header_colors).each do |theme, token|
      ratio = contrast(oklch(token, theme), oklch("surface-raised", theme))

      assert_operator ratio, :>=, AAA, "#{token} in #{theme} is #{ratio.round(2)}:1"
    end
  end

  def test_every_color_is_at_least_seven_to_one
    styles = template[/^ +STYLES = \{.*?\}/m].scan(/text-([a-z-]+)/).flatten.uniq + ["text-heading"]

    assert_operator styles.size, :>=, 5, "the colors were not found in the template"
    assert_includes template[/^ +SCROLL = .*/], "bg-surface-sunken"
    [":root", ".dark"].product(styles).each do |theme, token|
      ratio = contrast(oklch(token, theme), oklch("surface-sunken", theme))

      assert_operator ratio, :>=, AAA, "#{token} in #{theme} is #{ratio.round(2)}:1"
    end
  end
end
