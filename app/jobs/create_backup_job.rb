class CreateBackupJob < ApplicationJob
  include ActiveJob::Status

  JOB_ID_FORMAT = /\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/

  # Path of a user's backup file, or nil when job_id isn't a job UUID.
  # Keying on the user id means one user can't fetch another's backup.
  def self.path_for(user, job_id)
    return nil unless job_id.is_a?(String) && JOB_ID_FORMAT.match?(job_id)

    File.join(Dir.tmpdir, "jscorer-backup-#{user.id}-#{job_id}.json")
  end

  def perform(user)
    s = ActiveModelSerializers::SerializableResource.new(user, include: '**')
    filename = self.class.path_for(user, job_id)
    File.write(filename, s.to_json)

    DeleteBackupJob.set(wait: 5.minutes).perform_later(filename)
  end
end
