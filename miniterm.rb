#!/usr/bin/env ruby
# frozen_string_literal: true

require 'io/console'

def usage!
  warn "usage: #{File.basename($PROGRAM_NAME)} <serial-device>"
  exit 1
end

device_path = ARGV[0] or usage!
serial = File.open(device_path, File::RDWR | File::BINARY)
serial.sync = true

trap('INT') { exit 0 }

begin
  STDIN.raw do
    loop do
      ready = IO.select([serial, STDIN], nil, nil, 0.1)
      next unless ready

      if ready[0].include?(serial)
        data = serial.read_nonblock(1024, exception: false)
        case data
        when nil
          break
        when :wait_readable
        else
          STDOUT.write(data)
          STDOUT.flush
        end
      end

      if ready[0].include?(STDIN)
        data = STDIN.read_nonblock(1024, exception: false)
        case data
        when nil
          break
        when :wait_readable
        else
          serial.write(data)
          serial.flush
        end
      end
    end
  end
ensure
  serial.close if serial && !serial.closed?
end
