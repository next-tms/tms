module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      user = nil
      catch(:warden) { user = env['warden'].user }
      self.current_user = user || reject_unauthorized_connection
    end
  end
end
