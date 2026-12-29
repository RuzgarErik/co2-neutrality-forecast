% tune_trees.m
% Grid search for the BAGGED trees, on practice years only.
% Run the panel section of CarbonNeutrality.m first, this needs "panel".
if ~exist('panel', 'var')
    error('Run the panel section of CarbonNeutrality.m first')
end
panel_data = panel;                 % parfor wants to see it created here

% ---- what we try ----
leaf_sizes     = [5, 10, 20, 40];
feature_counts = [2, 3, 5];

% practice origins: the last target is 2010 + 7 = 2017, so 2019-2025 stays unseen
origin_years = 1996:2010;
n_origins    = numel(origin_years);
minimum_gain = 0.1;                 % smaller gains are just noise

current        = tree_settings("bagged");
tuning_results = table();

% ---- try every combination ----
for leaf_size = leaf_sizes
    for feature_count = feature_counts
        tic
        settings            = current;
        settings.min_leaf   = leaf_size;
        settings.n_features = feature_count;
        origin_errors       = zeros(1, n_origins);

        parfor k = 1:n_origins
            forecasts = forecast_trees(panel_data, "bagged", ...
                origin_years(k), settings);
            scores = score_forecasts(forecasts);

            % error of the typical country for this origin
            origin_errors(k) = median(scores.MAPE, 'omitnan');
        end

        one_result = table();
        one_result.min_leaf      = leaf_size;
        one_result.n_features    = feature_count;
        one_result.average_error = mean(origin_errors);
        tuning_results = [tuning_results; one_result];

        fprintf('leaf %2d, features %d: error %.2f  (%.0f seconds)\n', ...
            leaf_size, feature_count, one_result.average_error, toc);

        % save after every combo, so a crash doesn't eat the results
        writetable(tuning_results, fullfile('results', 'tuning_bagged.csv'));
    end
end

% ---- show and save the sorted version ----
tuning_results = sortrows(tuning_results, 'average_error');
disp(tuning_results)
writetable(tuning_results, fullfile('results', 'tuning_bagged.csv'));

% ---- pick the winner ----
is_current = tuning_results.min_leaf == current.min_leaf & ...
    tuning_results.n_features == current.n_features;
gain = tuning_results.average_error(is_current) - tuning_results.average_error(1);

if gain > minimum_gain
    fprintf('SWITCH to the top row (gain %.2f)\n', gain);
else
    fprintf('KEEP the current settings (best gain is only %.2f)\n', gain);
end

% ---- plot ----
figure
tuning_plot = heatmap(tuning_results, 'n_features', 'min_leaf', ...
    'ColorVariable', 'average_error');
tuning_plot.XLabel = 'Features per split';
tuning_plot.YLabel = 'Minimum leaf size';
tuning_plot.Title  = 'Bagged: average practice error (%), lower is better';