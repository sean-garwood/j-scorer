class RestoreFromBackupJob < ApplicationJob
  include ActiveJob::Status

  MATCH_FIELDS = %i[show_date date_played play_type
                    round_one_score round_two_score final_result].freeze

  # Skips games that were in the account before the restore began. Games
  # that match each other within the file are all restored.
  def perform(user, games)
    existing = user.games.select(*MATCH_FIELDS).to_set { |game| match_key(game) }
    skipped = 0
    status.update(skipped: skipped)
    progress.total = games.count
    games.each do |game|
      attributes = parameterize_game(game)
      # Game.new casts the file's strings to the types the database returns.
      if existing.include?(match_key(Game.new(attributes.slice(*MATCH_FIELDS))))
        # Update before progress, so the final progress has the final count.
        status.update(skipped: skipped += 1)
      else
        user.games.create!(attributes)
      end
      progress.increment
    end
  end

  private

  def match_key(game)
    if undated?(game)
      return game.values_at(*MATCH_FIELDS.without(:date_played))
    end

    # The game page edits date_played to the minute, dropping any seconds.
    [game.show_date, game.date_played.to_i / 60]
  end

  # Checks the year because a backup file shifts the placeholder set by
  # Game#add_default_date_played: its UTC offset loses the seconds.
  def undated?(game)
    game.date_played.nil? || game.date_played.utc.year < 1
  end

  def parameterize_game(game)
    { show_date: game[:show_date],
      date_played: game[:date_played],
      play_type: game[:play_type],
      rerun: game[:rerun],
      round_one_score: game[:round_one_score],
      round_two_score: game[:round_two_score],
      final_result: game[:final_result],
      sixths_attributes: parameterize_sixths(game[:sixths_attributes]),
      final_attributes: parameterize_final(game[:final_attributes]) }
  end

  def parameterize_sixths(sixths)
    result = []
    sixths.each do |sixth|
      result.append({ type: sixth[:type],
                      board_position: sixth[:board_position],
                      title: sixth[:title],
                      topics_string: sixth[:topics_string],
                      result1: sixth[:result1],
                      result2: sixth[:result2],
                      result3: sixth[:result3],
                      result4: sixth[:result4],
                      result5: sixth[:result5] })
    end
    result
  end

  def parameterize_final(final)
    { category_title: final[:category_title],
      topics_string: final[:topics_string],
      result: final[:result],
      first_right: final[:first_right],
      second_right: final[:second_right],
      third_right: final[:third_right] }
  end
end
