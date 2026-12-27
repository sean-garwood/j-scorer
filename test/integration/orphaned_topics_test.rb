require 'test_helper'

class OrphanedTopicsTest < ActionDispatch::IntegrationTest
  WRITE_SQL = /\b(INSERT\s+INTO|UPDATE\s+"?\w+"?\s+SET|DELETE\s+FROM|FOR\s+UPDATE)\b/i

  def setup
    @user = users(:dave)
    @original_sample_user = ENV['SAMPLE_USER']
    ENV['SAMPLE_USER'] = @user.id.to_s
  end

  def teardown
    ENV['SAMPLE_USER'] = @original_sample_user
  end

  test 'stats pages do not write to the database' do
    orphan = @user.topics.create!(name: 'Orphan')
    log_in_here(@user)
    shared_path = "/shared/#{@user.shared_stats_name}"
    ['/stats', '/sample', shared_path].each do |path|
      queries = capture_sql { get path }
      assert_response :success
      assert(queries.any? { |sql| sql.include?('category_topics') })
      assert_empty queries.grep(WRITE_SQL), "GET #{path} wrote"
    end
    assert Topic.exists?(orphan.id)
  end

  test 'topics report ignores existing orphans' do
    create_game(topics_string: 'Used, Shared')
    log_in_here(@user)
    get '/stats'
    heading = topics_heading

    @user.topics.create!(name: 'Orphan')
    get '/stats'
    assert_equal heading, topics_heading
    assert_select '#topicTable a', text: 'Orphan', count: 0
  end

  test 'destroying a game deletes only the topics it orphans' do
    game = create_game(topics_string: 'Only here, Shared',
                       final_topics: 'Final only')
    create_game(topics_string: 'Shared')
    others = create_game(user: users(:steve), topics_string: 'Only here')
    log_in_here(@user)
    delete delete_path(game.game_id)

    assert_not Game.exists?(game.id)
    assert_equal ['Shared'], names_among('Only here', 'Shared', 'Final only')
    assert_equal ['Only here'], others.sixths.first.topics.map(&:name)
  end

  test 'replacing topics deletes only the topics it orphans' do
    game = create_game(topics_string: 'Dropped, Shared, Kept')
    create_game(topics_string: 'Shared')
    kept = @user.topics.find_by!(name: 'Kept')
    update_topics(game, 'Kept, Added')

    assert_equal %w[Added Kept Shared],
                 names_among('Dropped', 'Shared', 'Kept', 'Added')
    assert Topic.exists?(kept.id)
  end

  test 'saving a game deletes orphans that already exist' do
    @user.topics.create!(name: 'Orphan')
    others = users(:steve).topics.create!(name: 'Orphan')
    create_game(topics_string: 'Used')

    assert_equal ['Used'], names_among('Orphan', 'Used')
    assert Topic.exists?(others.id)
  end

  test 'saving or destroying a game deletes its orphans in one statement' do
    game = create_game(topics_string: 'One, Two, Three', final_topics: 'Four')
    [-> { update_topics(game, 'Five, Six') }, -> { game.destroy }].each do |write|
      deletes = capture_sql(&write).grep(/DELETE FROM "topics"/)
      assert_equal 1, deletes.size
    end
    assert_empty names_among('One', 'Two', 'Three', 'Four', 'Five', 'Six')
  end

  # Ruby downcases İ to two characters, and Postgres to one.
  test 'a topic that Ruby and Postgres downcase differently is kept' do
    game = create_game(topics_string: 'İstanbul')
    topic = @user.topics.find_by!(name: 'İstanbul')
    update_topics(game, 'İstanbul, istanbul')

    assert_equal [topic], game.reload.sixths.first.topics.to_a
    log_in_here(@user)
    get topic_path('İstanbul')
    assert_response :success
  end

  test 'a topic that moves between categories in one save is kept' do
    game = create_game(topics_string: 'Mover')
    topic = @user.topics.find_by!(name: 'Mover')
    game.reload.update!(
      sixths_attributes: [{ id: game.sixths.first.id, topics_string: '' }],
      final_attributes: { id: game.final.id, topics_string: 'Mover' }
    )

    assert_empty game.sixths.first.reload.topics
    assert_equal [topic], game.final.reload.topics.to_a
  end

  test 'a rolled-back destroy keeps its topics' do
    game = create_game(topics_string: 'Only here')
    Game.transaction(requires_new: true) do
      game.destroy
      raise ActiveRecord::Rollback
    end

    assert_equal ['Only here'], names_among('Only here')
    assert_equal 1, game.reload.sixths.first.topics.count
  end

  private

  def create_game(topics_string:, user: @user, final_topics: '')
    user.games.create!(
      show_date: TEST_SHOW_DATE, play_type: 'regular',
      sixths_attributes: [{ type: 'RoundOneCategory', board_position: 1,
                            topics_string: }],
      final_attributes: { topics_string: final_topics }
    )
  end

  def update_topics(game, topics_string)
    sixth_id = game.reload.sixths.first.id
    game.update!(sixths_attributes: [{ id: sixth_id, topics_string: }])
  end

  def names_among(*names)
    @user.topics.where(name: names).order(:name).pluck(:name)
  end

  def topics_heading
    css_select('#topics h2').text.squish
  end

  def capture_sql(&block)
    queries = []
    callback = ->(event) { queries << event.payload[:sql] }
    ActiveSupport::Notifications.subscribed(callback, 'sql.active_record', &block)
    queries
  end
end
