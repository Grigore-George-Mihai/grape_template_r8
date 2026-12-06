# frozen_string_literal: true

RSpec.configure do |config|
  next unless defined?(Bullet)

  config.around do |example|
    if example.metadata[:bullet] == false
      prev_enable = Bullet.enable?
      Bullet.enable = false
      example.run
      Bullet.enable = prev_enable
    else
      Bullet.start_request
      example.run
      # Bullet 8 dropped the public `Bullet.raise` reader (only `raise=` is public),
      # so we always call perform_out_of_channel_notifications and let Bullet's
      # internal raise-config decide whether to raise vs. log.
      Bullet.perform_out_of_channel_notifications if Bullet.notification?
      Bullet.end_request
    end
  end
end
