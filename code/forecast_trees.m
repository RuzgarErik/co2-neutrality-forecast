function predictions = forecast_trees(panel, method, origin_year, settings)
% Bagged or boosted trees, one model per horizon (1 to 7 years ahead)
%   method   = "bagged" or "boosted"
%   settings = optional, only the tuning scripts use it

max_horizon = 7;
min_co2     = 1;

if nargin < 4
    settings = tree_settings(method);
end

feature_names = {'feat_co2_growth', 'feat_co2_growth_lag1', ...
    'feat_co2_growth_lag2', 'feat_co2_growth_lag3', ...
    'feat_co2_growth_avg5', 'feat_pop_growth', ...
    'feat_gdp_pc_growth', 'feat_log_intensity', ...
    'feat_log_co2_pc'};

% same rows as in the app: from 1950, big enough, with gdp
cards = panel(panel.in_window & panel.co2 >= min_co2 & panel.has_gdp_pop, :);

% the exam cards: one per country, standing at the origin
is_test        = cards.year == origin_year;
test_features  = cards{is_test, feature_names};
test_countries = cards.iso_code(is_test);
co2_now        = cards.co2(is_test);
n_countries    = sum(is_test);

% we train the biggest number of trees, smaller counts reuse the same model
most_trees = max(settings.tree_counts);

pieces = {};

for horizon = 1:max_horizon
    target_name = sprintf('target_growth_h%d', horizon);
    target      = cards.(target_name);

    % training cards: the answer was already known at the origin
    is_train       = (cards.year + horizon <= origin_year) & ~isnan(target);
    train_features = cards{is_train, feature_names};
    train_answers  = target(is_train);

    rng(1, 'twister');                       % same random trees every run

    if method == "boosted"
        small_tree = templateTree( ...
            'MaxNumSplits', settings.max_splits, ...
            'MinLeafSize', settings.min_leaf);
        model = fitrensemble(train_features, train_answers, ...
            'Method', 'LSBoost', ...
            'NumLearningCycles', most_trees, ...
            'LearnRate', settings.learn_rate, ...
            'Learners', small_tree);
    elseif method == "bagged"
        deep_tree = templateTree( ...
            'MinLeafSize', settings.min_leaf, ...
            'NumVariablesToSample', settings.n_features);
        model = fitrensemble(train_features, train_answers, ...
            'Method', 'Bag', ...
            'NumLearningCycles', most_trees, ...
            'Learners', deep_tree);
    else
        error('method must be "bagged" or "boosted"')
    end

    for n_trees = settings.tree_counts
        % only use the first n_trees trees of the model
        predicted_growth = predict(model, test_features, ...
            'Learners', 1:n_trees);

        % several tree counts at once: put the count in the name
        if numel(settings.tree_counts) > 1
            model_name = method + "_" + n_trees;
        else
            model_name = method;
        end

        one_horizon = table();
        one_horizon.model       = repmat(model_name, n_countries, 1);
        one_horizon.country     = test_countries;
        one_horizon.origin_year = repmat(origin_year, n_countries, 1);
        one_horizon.horizon     = repmat(horizon, n_countries, 1);
        one_horizon.target_year = repmat(origin_year + horizon, n_countries, 1);
        one_horizon.y_true      = co2_now .* exp(target(is_test));    % actual Mt
        one_horizon.y_pred      = co2_now .* exp(predicted_growth);   % forecast Mt

        has_answer    = ~isnan(one_horizon.y_true);
        pieces{end+1} = one_horizon(has_answer, :);
    end
end

predictions = vertcat(pieces{:});
end