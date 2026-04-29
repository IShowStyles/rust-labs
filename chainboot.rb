#!/usr/bin/env ruby
# frozen_string_literal: true

require 'io/console'

def usage!
  warn "usage: #{File.basename($PROGRAM_NAME)} <serial-device> <payload-file>"
  exit 1
end

device_path = ARGV[0] or usage!
payload_path = ARGV[1] or usage!

payload = File.binread(payload_path)
serial = File.open(device_path, File::RDWR | File::BINARY)
serial.sync = true

begin
  ready = +''
  timeout_at = Time.now + 10

  loop do
    raise "timeout waiting for loader banner" if Time.now > timeout_at

    chunk = serial.read_nonblock(256, exception: false)
    case chunk
    when nil
      sleep 0.05
      next
    when :wait_readable
      sleep 0.05
      next
    else
      ready << chunk
      STDOUT.write(chunk)
      STDOUT.flush
      break if ready.include?("MiniLoad ready")
    end
  end

  serial.write("#{payload.bytesize}\n")
  serial.write(payload)
  serial.flush

  puts "sent #{payload.bytesize} bytes to #{device_path}"
ensure
  serial.close if serial && !serial.closed?
end
