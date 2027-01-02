require 'open3'
require 'yaml'

metadata = YAML.safe_load(File.read('safe-chain/action.yml'))
inputs = metadata.fetch('inputs')
abort 'Safe Chain tag must include a release version' unless inputs.fetch('version').fetch('default').match?(/\A\d+\.\d+\.\d+\z/)
digest = inputs.fetch('installer-sha256').fetch('default')
abort 'Installer checksum must be a SHA-256 digest' unless digest.match?(/\A[0-9a-f]{64}\z/)

runs = metadata.fetch('runs')
abort 'Expected a composite action' unless runs.fetch('using') == 'composite'
steps = runs.fetch('steps').select { |step| step.key?('run') }
abort 'No inline commands to validate' if steps.empty?
steps.each do |step|
  abort 'Expected Bash for inline commands' unless step.fetch('shell') == 'bash'
  _, errors, status = Open3.capture3('bash', '-n', stdin_data: step.fetch('run'))
  abort "#{step['name']}: #{errors}" unless status.success?
  puts "Validated #{step.fetch('name')}"
end
