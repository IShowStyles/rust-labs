#!/usr/bin/env ruby
# frozen_string_literal: true

def usage!
  warn "usage: #{File.basename($PROGRAM_NAME)} <seconds> <command> [args...]"
  exit 1
end

timeout_arg = ARGV.shift
usage! unless timeout_arg
timeout_s = Float(timeout_arg)
command = ARGV
usage! if command.empty?

pid = Process.spawn(*command)
deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout_s
status = nil

loop do
  waited = Process.waitpid2(pid, Process::WNOHANG)
  if waited
    _, status = waited
    break
  end

  remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
  if remaining <= 0
    begin
      Process.kill('TERM', pid)
    rescue Errno::ESRCH
    end

    sleep 0.5

    begin
      Process.kill('KILL', pid)
    rescue Errno::ESRCH
    end

    exit 124
  end

  sleep [remaining, 0.1].min
end

exit status.exitstatus if status.exited?
exit 128 + status.termsig if status.signaled?
exit 1
