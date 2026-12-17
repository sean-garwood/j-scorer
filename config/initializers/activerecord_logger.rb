# Remove debug logs from ActiveRecord (which fill the logs with
# unhelpful SQL-query text).
ActiveSupport.on_load(:active_record) { logger.level = Logger::INFO }
