# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"

module ModelrailsUi
  # Compares an app's copies with two releases of the gem, each written out by that release's own generators.
  class AppUpdate
    Error = Class.new(StandardError)
    Change = Struct.new(:path, :kind, :content)
    Release = Struct.new(:files, :used)

    GENERATE = File.expand_path("app_update/generate.rb", __dir__)
    LOCKED = /^    modelrails_ui \((\S+)\)$/
    # git sets these for a hook, and they would point these commands at the wrong repository.
    NO_GIT = {"GIT_DIR" => nil, "GIT_INDEX_FILE" => nil, "GIT_WORK_TREE" => nil}.freeze

    def initialize(app:, gem_root:, from: nil, to: nil)
      @app = File.expand_path(app)
      @gem_root = gem_root
      raise Error, "there is no app at #{@app}" unless File.directory?(@app)

      @from = version(from || locked)
      @to = version(to || newest)
      raise Error, "the app has #{@from}, which is newer than #{@to}" if @from > @to
    end

    attr_reader :from, :to

    def changes
      @changes ||= Dir.mktmpdir("modelrails_ui") do |dir|
        old, new = [from, to].map { |version| release(version, "#{dir}/#{version}") }
        (old.files.keys | new.files.keys).sort.filter_map { |path| change(path, old.files[path], new, dir) }
      end
    end

    # Writes the changes that have content, and answers them.
    def write
      raise Error, "the app has uncommitted changes. Commit or stash them first" unless uncommitted.empty?

      changes.select(&:content).each do |change|
        file = "#{@app}/#{change.path}"
        FileUtils.mkdir_p(File.dirname(file))
        File.binwrite(file, change.content)
      end
    end

    private

    def uncommitted
      run("git", "-C", @app, "status", "--porcelain")
    rescue Error
      raise Error, "the app isn't in a git repository, so there would be no way back"
    end

    def change(path, old, new, dir)
      ours = read("#{@app}/#{path}")
      theirs = new.files[path]
      return (Change.new(path, :new, theirs) if theirs && !old && new.used.include?(path)) unless ours
      return if theirs == ours || theirs == old
      return Change.new(path, :gone) unless theirs
      return Change.new(path, :taken) unless old
      return Change.new(path, :replaced, theirs) if ours == old

      merge(path, ours, old, theirs, dir)
    end

    def merge(path, ours, old, theirs, dir)
      names = {"yours" => ours, "modelrails_ui #{from}" => old, "modelrails_ui #{to}" => theirs}
      sides = names.values.each_with_index.map { |text, index| "#{dir}/side#{index}".tap { |file| File.binwrite(file, text) } }
      merged, status = Open3.capture2(NO_GIT, "git", "merge-file", "-p", *names.keys.flat_map { |name| ["-L", name] }, *sides, binmode: true)
      # The status is the number of clashes, or more than 127 when git couldn't do it.
      raise Error, "git couldn't combine #{path}" if status.exitstatus > 127

      return if merged == ours

      Change.new(path, status.success? ? :merged : :clash, merged)
    end

    def release(version, dir)
      source, out = "#{dir}/gem", "#{dir}/out"
      FileUtils.mkdir_p(source)
      git("archive", "-o", "#{dir}/gem.tar", "refs/tags/v#{version}", "lib")
      run("tar", "-xf", "#{dir}/gem.tar", "-C", source)
      run(RbConfig.ruby, GENERATE, source, out, @app)
      used = written("#{out}/used")
      Release.new(written("#{out}/rest").merge(used), used.keys)
    end

    # Each component is in a folder of its own, with what it depends on.
    def written(dir)
      Dir.glob("#{dir}/*/**/*").select { |file| File.file?(file) }.to_h do |file|
        [file.delete_prefix("#{dir}/").split("/", 2).last, File.binread(file)]
      end
    end

    def read(file) = (File.binread(file) if File.file?(file))

    def locked
      File.read("#{@app}/Gemfile.lock")[LOCKED, 1] || raise(Errno::ENOENT)
    rescue Errno::ENOENT
      raise Error, "can't tell which version the app has. Pass --from"
    end

    def newest
      git("tag", "--list", "v*").split.map { |tag| tag.delete_prefix("v") }
        .select { |name| Gem::Version.correct?(name) }.max_by { |name| Gem::Version.new(name) } ||
        raise(Error, "this copy of the gem has no release tags. Run git fetch --tags")
    end

    def version(name)
      number = name.delete_prefix("v")
      git("rev-parse", "--quiet", "--verify", "refs/tags/v#{number}")
      Gem::Version.new(number)
    rescue Error
      raise Error, "there is no release v#{number} in this copy of the gem"
    end

    def git(*args) = run("git", "-C", @gem_root, *args)

    def run(*command)
      out, status = Open3.capture2e(NO_GIT, *command)
      raise Error, "#{command.first(4).join(" ")} failed:\n#{out}" unless status.success?

      out
    end
  end
end
