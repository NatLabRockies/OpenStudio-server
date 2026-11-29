# *******************************************************************************
# OpenStudio(R), Copyright (c) Alliance for Sustainable Energy, LLC.
# See also https://openstudio.net/license
# *******************************************************************************

# Plain-Ruby spec (no database): the wait that keeps a batch_run start behind the earlier jobs of
# its analysis when several analysis_wrappers workers run.
require_relative '../../app/jobs/resque_jobs/start_order'

RSpec.describe ResqueJobs::StartOrder do
  let(:now) { [0.0] }
  let(:clock) { -> { now[0] } }
  let(:sleeper) { ->(s) { now[0] += s } }

  it 'returns at once when the earlier jobs are done' do
    calls = 0
    done = -> { calls += 1; true }
    expect(described_class.wait(earlier_done: done, clock: clock, sleeper: sleeper)).to be true
    expect(calls).to eq 1
    expect(now[0]).to eq 0.0
  end

  it 'waits until the earlier jobs are done' do
    answers = [false, false, true]
    expect(described_class.wait(earlier_done: -> { answers.shift }, poll: 5, clock: clock, sleeper: sleeper)).to be true
    expect(now[0]).to eq 10.0
  end

  it 'gives up after the timeout and reports it' do
    expect(described_class.wait(earlier_done: -> { false }, timeout: 20, poll: 5, clock: clock, sleeper: sleeper)).to be false
    expect(now[0]).to eq 20.0
  end

  it 'applies only to batch_run starts' do
    expect(described_class.batch_run?('batch_run')).to be true
    expect(described_class.batch_run?('batch_run_local')).to be true
    expect(described_class.batch_run?('lhs')).to be false
  end
end
