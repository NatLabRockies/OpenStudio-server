# *******************************************************************************
# OpenStudio(R), Copyright (c) Alliance for Sustainable Energy, LLC.
# See also https://openstudio.net/license
# *******************************************************************************

module ResqueJobs
  # Keeps the jobs of one analysis in order when more than one analysis_wrappers worker runs.
  # Analysis#start enqueues one InitializeAnalysis per job (for example lhs, then batch_run). With a
  # single worker the queue order runs them in turn; with several, batch_run can initialize and
  # enqueue RunAnalysis before lhs has made the data points, and the analysis completes with
  # every point never run. A batch_run start therefore waits until every earlier job of its
  # analysis is completed.
  module StartOrder
    DEFAULT_TIMEOUT = 3600
    DEFAULT_POLL = 5

    # Wait until earlier_done.call is true. Returns true when it is, false after timeout seconds
    # (the caller logs and goes on, which is the old behaviour). clock and sleeper are injectable
    # for tests.
    def self.wait(earlier_done:, timeout: DEFAULT_TIMEOUT, poll: DEFAULT_POLL,
                  clock: -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }, sleeper: ->(s) { sleep s })
      t0 = clock.call
      loop do
        return true if earlier_done.call
        return false if clock.call - t0 >= timeout

        sleeper.call(poll)
      end
    end

    def self.batch_run?(analysis_type)
      analysis_type.to_s.start_with?('batch_run')
    end
  end
end
