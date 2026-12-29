% tune_boosted.m
% Grid search for the BOOSTED trees, on practice years only.
% Run the panel section of CarbonNeutrality.m first, this needs "panel".

if ~exist('panel', 'var')
    error('Run the panel section of CarbonNeutrality.m first')
end
panel_data = panel;                 % parfor wants to see it created here

% ---- what we try ----
learn_rates  = [0.03, 0.05, 0.1];
split_counts = [3, 5, 7];
tree_counts  = [100, 200, 400];     % trained once with 400, the rest is free

% practice origins: the last target is 2010 + 7 = 2017, so 2019-2025 stays unseen
origin_years  = 1996:2010;
n_origins     = numel(origin_years);
n_tree_counts = numel(tree_counts);
minimum_gain  = 0.1;                % smaller gains are just noise

current        = tree_settings("boosted");
tuning_results = table();

% ---- try every combination ----
for learn_rate = learn_rates
    for split_count = split_counts
        tic
        settings             = current;
        settings.learn_rate  = learn_rate;
        settings.max_splits  = split_count;
        settings.tree_counts = tree_counts;
        origin_errors        = zeros(n_origins, n_tree_counts);

        parfor k = 1:n_origins
            forecasts = forecast_trees(panel_data, "boosted", ...
                origin_years(k), settings);
            scores = score_forecasts(forecasts);

            % error of the typical country, for each tree count
            one_row = zeros(1, n_tree_counts);
            for t = 1:n_tree_counts
                wanted_name = "boosted_" + tree_counts(t);
                is_wanted   = string(scores.model) == wanted_name;
                one_row(t)  = median(scores.MAPE(is_wanted), 'omitnan');
            end
            origin_errors(k, :) = one_row;
        end

        average_errors = mean(origin_errors, 1);

        for t = 1:n_tree_counts
            one_result = table();
            one_result.learn_rate    = learn_rate;
            one_result.max_splits    = split_count;
            one_result.n_trees       = tree_counts(t);
            one_result.average_error = average_errors(t);
            tuning_results = [tuning_results; one_result];

            fprintf('rate %.2f, splits %d, trees %d: error %.2f\n', ...
                learn_rate, split_count, tree_counts(t), average_errors(t));
        end
        fprintf('   (%.0f seconds)\n', toc);
        writetable(tuning_results, fullfile('results', 'tuning_boosted.csv'));
    end
end

% ---- show and save ----
tuning_results = sortrows(tuning_results, 'average_error');
disp(tuning_results)
writetable(tuning_results, fullfile('results', 'tuning_boosted.csv'));

% ---- pick the winner ----
is_current = tuning_results.learn_rate == current.learn_rate & ...
    tuning_results.max_splits == current.max_splits & ...
    tuning_results.n_trees == current.tree_counts;
gain = tuning_results.average_error(is_current) - tuning_results.average_error(1);

if gain > minimum_gain
    fprintf('SWITCH to the top row (gain %.2f)\n', gain);
else
    fprintf('KEEP the current settings (best gain is only %.2f)\n', gain);
end
