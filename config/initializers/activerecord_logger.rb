# Remove debug logs from ActiveRecord (which fill the logs with
# unhelpful SQL-query text).
# on_load: touching ActiveRecord::Base here would load it before the
# new_framework_defaults_* initializers set its config.
ActiveSupport.on_load(:active_record) { logger.level = Logger::INFO }
