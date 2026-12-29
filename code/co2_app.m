function co2_app(panel, future)
% Carbon neutrality dashboard: Country, Neutrality, Regions, World map, Ranking and Models
%   needs neutrality_plan.m, dataset/world_borders.csv and dataset/regions.csv
%   panel  = the table from build_panel
%   future = the 2025 forecasts with bands (2050 section of the live script)

% ---- change these lines ----
group_line = 'İstanbul Teknik Üniversitesi   |   MYZ 307E   |  Rüzgar ERİK  İbrahim Ethem Eryaşar  Emre Bahçeci';
logo_file  = 'logo_beyaz.png';          % put it in the main project folder
first_shown  = 1950;                  % first year on the plots
default_goal = 20;                    % 2050 target, % of the highest year ever

% ---- colors ----
navy   = [0.04, 0.15, 0.32];
gold   = [0.90, 0.72, 0.30];
blue   = [0.00, 0.35, 0.75];
orange = [0.88, 0.45, 0.10];
green  = [0.00, 0.50, 0.25];
purple = [0.55, 0.20, 0.65];
light  = [0.95, 0.96, 0.98];
grey   = [0.45, 0.50, 0.58];
no_data = [0.85, 0.85, 0.85];

% ---- one row of facts per country, biggest emitter first ----
latest     = panel(panel.year == 2025 & ~isnan(panel.co2), :);
last_step  = future(future.horizon == 7, :);
[~, place] = ismember(last_step.country, latest.iso_code);

facts          = table();
facts.code     = last_step.country;
facts.name     = string(latest.country(place));
facts.now      = latest.co2(place);
facts.later    = last_step.y_pred;
facts.change   = 100 * (facts.later ./ facts.now - 1);
facts.person   = 1e6 * facts.now ./ latest.population(place);    % tonnes per person
facts.wiggle   = 100 * latest.feat_volatility(place);
facts          = sortrows(facts, 'now', 'descend');
n_countries    = height(facts);
[menu_names, menu_rows] = sort(facts.name);

% ---- the two numbers behind the sliders, shared by all tabs ----
goal_share = default_goal;            % target slider
your_cut   = 0;                       % cut slider
plan       = neutrality_plan(panel, future, goal_share / 100);

% world average per person, for the small plot
person_years = (first_shown:2025)';
world_person = zeros(size(person_years));
for i = 1:numel(person_years)
    has_both        = panel.year == person_years(i) & ~isnan(panel.co2) & ~isnan(panel.population);
    world_person(i) = 1e6 * sum(panel.co2(has_both)) / sum(panel.population(has_both));
end

% ---- which country belongs to which region ----
region_list    = readtable(fullfile('dataset', 'regions.csv'), 'TextType', 'string');
region_names   = ["Asia", "North America", "Europe", "Africa", "South America", "Oceania", "European Union"];
n_regions      = numel(region_names);        % the last one, the EU, is also part of Europe
[~, list_row]  = ismember(facts.code, region_list.iso_code);
country_region = region_list.region(list_row);
country_in_eu  = region_list.eu(list_row) == 1;
region_colors  = [0.85, 0.35, 0.05; 0.00, 0.35, 0.75; 0.00, 0.50, 0.25; ...
                  0.90, 0.68, 0.10; 0.55, 0.20, 0.65; 0.35, 0.65, 0.80];

% ==== the window and the header ====
window = uifigure('Name', 'Carbon Neutrality Dashboard', 'Position', [60, 60, 1300, 800], 'Color', light);
main   = uigridlayout(window, [2, 1]);
main.RowHeight       = {84, '1x'};
main.Padding         = [0, 0, 0, 0];
main.RowSpacing      = 0;
main.BackgroundColor = light;

header = uigridlayout(main, [2, 3]);
header.RowHeight       = {'3x', '2x'};
header.ColumnWidth     = {70, '1x', 260};
header.Padding         = [18, 8, 18, 8];
header.RowSpacing      = 0;
header.BackgroundColor = navy;

if isfile(logo_file)
    logo = uiimage(header, 'ImageSource', logo_file);
    logo.Layout.Row    = [1, 2];
    logo.Layout.Column = 1;
end
heading = uilabel(header, 'Text', 'Carbon Neutrality Dashboard', ...
    'FontSize', 26, 'FontWeight', 'bold', 'FontColor', 'w');
heading.Layout.Row    = 1;
heading.Layout.Column = 2;
subtitle = uilabel(header, 'Text', group_line, 'FontSize', 13, 'FontColor', [0.80, 0.86, 0.95]);
subtitle.Layout.Row    = 2;
subtitle.Layout.Column = 2;
badge = uilabel(header, 'Text', sprintf('One model, %d countries', n_countries), ...
    'FontSize', 16, 'FontWeight', 'bold', 'FontColor', gold, 'HorizontalAlignment', 'right');
badge.Layout.Row    = [1, 2];
badge.Layout.Column = 3;

tabs        = uitabgroup(main);
country_tab = uitab(tabs, 'Title', 'Country',   'BackgroundColor', light);
plan_tab    = uitab(tabs, 'Title', 'Neutrality 2050', 'BackgroundColor', light);
region_tab  = uitab(tabs, 'Title', 'Regions',   'BackgroundColor', light);
map_tab     = uitab(tabs, 'Title', 'World map', 'BackgroundColor', light);
rank_tab    = uitab(tabs, 'Title', 'Ranking',   'BackgroundColor', light);
models_tab  = uitab(tabs, 'Title', 'Models',    'BackgroundColor', light);

% ==== tab 1: one country ====
page = uigridlayout(country_tab, [4, 1]);
page.RowHeight       = {50, 44, 84, '1x'};
page.BackgroundColor = light;
country_ui = make_controls(page, cellstr(menu_names)', 1:n_countries, ...
    find(menu_names == "Turkey"), @(source, ~) pick_country(source.Value));

card_labels = make_cards(page, {'CO2 in 2025', 'v2 forecast for 2032', 'Change by 2032', ...
    'Biggest emitter', 'Per person in 2025', 'Cut needed per year', '2050 with your cut'});

plots = uigridlayout(page, [2, 2]);
plots.ColumnWidth     = {'2x', '1x'};
plots.Padding         = [0, 0, 0, 0];
plots.BackgroundColor = light;
main_plot   = new_axes(plots, [1, 2], 1);
growth_plot = new_axes(plots, 1, 2);
person_plot = new_axes(plots, 2, 2);

% ==== tab 2: how far is the world from neutrality ====
plan_page = uigridlayout(plan_tab, [4, 1]);
plan_page.RowHeight       = {50, 44, 84, '1x'};
plan_page.BackgroundColor = light;
plan_choices = [{'Whole world'}, cellstr(region_names), cellstr(menu_names)'];
plan_numbers = [0, -(1:n_regions), 1:n_countries];      % 0 = world, minus = region, plus = country
plan_ui = make_controls(plan_page, plan_choices, plan_numbers, ...
    0, @(source, ~) pick_in_plan(source.Value));

[plan_labels, plan_titles] = make_cards(plan_page, {'CO2 in 2025', 'v2 forecast for 2032', 'Needed in 2032', ...
    'The gap in 2032', 'Countries off track', 'Cut per year, start now', 'Cut per year, start in 2032'});

plan_plots = uigridlayout(plan_page, [1, 2]);
plan_plots.ColumnWidth     = {'3x', '2x'};
plan_plots.Padding         = [0, 0, 0, 0];
plan_plots.BackgroundColor = light;
path_plot  = new_axes(plan_plots, 1, 1);
gap_plot   = new_axes(plan_plots, 1, 2);

% ==== tab 3: the regions next to each other ====
region_page = uigridlayout(region_tab, [3, 2]);
region_page.RowHeight       = {28, '1x', 230};
region_page.ColumnWidth     = {'3x', '2x'};
region_page.BackgroundColor = light;
region_help = uilabel(region_page, 'Text', '', 'FontSize', 14, 'FontColor', grey);
region_help.Layout.Row    = 1;
region_help.Layout.Column = [1, 2];
region_plot  = new_axes(region_page, 2, 1);
region_gap   = new_axes(region_page, 2, 2);
region_table = uitable(region_page, 'FontSize', 14, 'ColumnName', {'Region', 'Countries', '2025 (Mt)', ...
    '2032 (Mt)', 'Change (%)', 'Tonnes/person', 'Needed in 2032 (Mt)', 'Gap (Mt)', 'Cut needed (%/year)', 'Off track'}, ...
    'CellSelectionCallback', @(~, event) open_region(event.Indices));
region_table.Layout.Row    = 3;
region_table.Layout.Column = [1, 2];

% ==== tab 4: the world map ====
map_page = uigridlayout(map_tab, [2, 1]);
map_page.RowHeight       = {50, '1x'};
map_page.BackgroundColor = light;

map_controls = uigridlayout(map_page, [1, 3]);
map_controls.ColumnWidth     = {320, 90, '1x'};
map_controls.Padding         = [0, 0, 20, 0];
map_controls.BackgroundColor = light;
map_menu = uidropdown(map_controls, 'Items', {'CO2 by year, then v2 to 2032', ...
    'v2 forecast: change since 2025', 'On track for 2050?', 'The needed path to 2050 (goal)'}, ...
    'ItemsData', 1:4, 'Value', 1, 'FontSize', 15, 'ValueChangedFcn', @(~, ~) new_map());
play_button = uibutton(map_controls, 'Text', 'Play', 'FontSize', 15, 'FontWeight', 'bold', ...
    'BackgroundColor', navy, 'FontColor', 'w', 'ButtonPushedFcn', @(~, ~) play_years());
year_slider = uislider(map_controls, 'Limits', [1950, 2032], 'Value', 2025, ...
    'MajorTicks', [1950:15:2025, 2032], 'MinorTicks', [], 'ValueChangedFcn', @(~, ~) draw_map());

map_plot   = new_axes(map_page, 2, 1);
borders    = readtable(fullfile('dataset', 'world_borders.csv'), 'TextType', 'string');
n_shapes   = max(borders.shape);
shape_code = strings(n_shapes, 1);
shapes     = cell(n_shapes, 1);
for i = 1:n_shapes
    outline       = borders(borders.shape == i, :);
    shape_code(i) = outline.iso_code(1);
    shapes{i}     = patch(map_plot, outline.lon, outline.lat, no_data, 'EdgeColor', 'w');
end
level_limits = [1, 10, 100, 1000, 5000];     % Mt
level_names  = {'under 1 Mt', '1-10', '10-100', '100-1000', '1000-5000', 'over 5000'};
level_colors = [1.00, 0.96, 0.80; 1.00, 0.85, 0.46; 0.99, 0.65, 0.30; ...
                0.96, 0.40, 0.20; 0.80, 0.10, 0.13; 0.45, 0.00, 0.10];
step_limits  = [-5, 0, 10];                  % change in %
step_names   = {'falls more than 5%', 'falls a little', 'rises up to 10%', 'rises more than 10%'};
step_colors  = [0.00, 0.35, 0.75; 0.60, 0.78, 0.95; 0.98, 0.78, 0.50; 0.85, 0.35, 0.05];
track_names  = {'off track', 'possible, must speed up', 'on track'};
track_colors = [0.85, 0.35, 0.05; 0.98, 0.85, 0.45; 0.00, 0.35, 0.75];

% empty patches that only exist for the legend
level_keys = gobjects(1, 6);
for i = 1:6
    level_keys(i) = patch(map_plot, nan, nan, level_colors(i, :));
end
step_keys = gobjects(1, 4);
for i = 1:4
    step_keys(i) = patch(map_plot, nan, nan, step_colors(i, :));
end
track_keys = gobjects(1, 3);
for i = 1:3
    track_keys(i) = patch(map_plot, nan, nan, track_colors(i, :));
end
axis(map_plot, 'equal')
axis(map_plot, 'off')
xlim(map_plot, [-180, 180])
ylim(map_plot, [-57, 85])

% ==== tab 5: ranking of all countries ====
rank_page = uigridlayout(rank_tab, [2, 2]);
rank_page.RowHeight       = {28, '1x'};
rank_page.ColumnWidth     = {'3x', '2x'};
rank_page.BackgroundColor = light;
rank_help = uilabel(rank_page, 'Text', '', ...
    'FontSize', 14, 'FontColor', grey);
rank_help.Layout.Row    = 1;
rank_help.Layout.Column = [1, 2];

rank_table = uitable(rank_page, 'Data', rank_rows(), 'ColumnSortable', true, 'FontSize', 13, ...
    'ColumnName', {'Country', '2025 (Mt)', '2032 (Mt)', 'Change (%)', 'Tonnes/person', ...
    'Jumpiness (%)', 'Cut needed (%/year)', '2050 path'}, ...
    'CellSelectionCallback', @(~, event) open_country(event.Indices));
rank_table.Layout.Row    = 2;
rank_table.Layout.Column = 1;

top_20   = sortrows(facts(1:20, :), 'change', 'descend');
top_plot = new_axes(rank_page, 2, 2);
top_bars = barh(top_plot, top_20.change, 'FaceColor', 'flat');
top_bars.CData = repmat(blue, 20, 1);
top_bars.CData(top_20.change >= 0, :) = repmat(orange, sum(top_20.change >= 0), 1);
yticks(top_plot, 1:20)
yticklabels(top_plot, cellstr(top_20.name))
ylim(top_plot, [0.3, 20.7])
xlabel(top_plot, 'Change in CO2 by 2032 (%)')
title(top_plot, 'The 20 biggest emitters')

% ==== tab 6: how good is the model ====
models_page = uigridlayout(models_tab, [3, 2]);
models_page.RowHeight       = {'1x', 28, 170};
models_page.BackgroundColor = light;

world_file = fullfile('results', 'compare_arima.csv');
if isfile(world_file)
    world_scores = readtable(world_file, 'TextType', 'string');
    old_names    = ["ridge_v2", "ridge", "boosted", "bagged", "drift", "flat", "arima"];
    new_names    = ["Ridge v2", "Ridge v1", "Boosted trees", "Bagged trees", "Drift", "No change", "ARIMA"];
    [~, spot]    = ismember(world_scores.model, old_names);
    draw_dots(new_axes(models_page, 1, 1), new_names(spot)', world_scores.median_MAPE, ...
        '151 countries, 2019-2025', 'Typical error (%), axis does not start at 0')
end
lstm_file = fullfile('results', 'compare_lstm.csv');
if isfile(lstm_file)
    lstm_scores = readtable(lstm_file, 'TextType', 'string');
    draw_dots(new_axes(models_page, 1, 2), lstm_scores.Model, lstm_scores.RMSE_Mt, ...
        'USA, 1 year ahead, 1997-2019', 'Error (Mt), axis does not start at 0')
end
tvp_file = fullfile('results', 'compare_tvpvar.csv');
if isfile(tvp_file)
    tvp_help = uilabel(models_page, 'FontSize', 14, 'FontColor', grey, ...
        'Text', 'Against the reference TVP-VAR: average miss in Mt, 2019-2025, lower is better');
    tvp_help.Layout.Row    = 2;
    tvp_help.Layout.Column = [1, 2];
    tvp_scores            = readtable(tvp_file, 'TextType', 'string');
    tvp_scores{:, 2:end}  = round(tvp_scores{:, 2:end}, 1);
    tvp_table = uitable(models_page, 'Data', tvp_scores, 'FontSize', 14);
    tvp_table.Layout.Row    = 3;
    tvp_table.Layout.Column = [1, 2];
end

tabs.SelectionChangedFcn = @(~, ~) tab_opened();
new_goal(default_goal)

% ==== callbacks: they run when you click something ====

    function pick_country(value)
        % a country was picked: both tabs show the same one
        country_ui.menu.Value = value;
        plan_ui.menu.Value    = value;
        your_cut              = needed_cut(value);
        refresh()
        draw_gap()
    end

    function pick_in_plan(value)
        % same, but this menu also has the whole world (0) and the regions (minus)
        if value > 0
            country_ui.menu.Value = value;
        end
        your_cut = needed_cut(value);
        refresh()
        draw_gap()
    end

    function new_goal(value)
        % the target moved: new plan for everyone, and the cut follows
        goal_share = round(value);
        plan       = neutrality_plan(panel, future, goal_share / 100);
        your_cut   = needed_cut(shown_now());
        refresh()
        draw_gap()
        draw_regions()
        rank_table.Data = rank_rows();
        rank_help.Text  = sprintf(['Click a column to sort, click a country to open it.   ', ...
            'Cut and verdict use the target of %d%% of the highest year'], goal_share);
        draw_map()
    end

    function new_cut(value)
        % the cut moved: the target stays, only your own path changes
        your_cut = round(value, 1);
        needed   = needed_cut(shown_now());
        if abs(your_cut - needed) < 0.06
            your_cut = needed;            % close enough, land exactly on the target
        end
        refresh()
    end

    function index = shown_now()
        % what the open tab is showing: 0 = world, minus = region, plus = country
        if tabs.SelectedTab == plan_tab
            index = plan_ui.menu.Value;
        else
            index = country_ui.menu.Value;
        end
    end

    function tab_opened()
        % if the tabs show different things (world and a country), start at the needed cut again
        is_slider_tab = tabs.SelectedTab == country_tab || tabs.SelectedTab == plan_tab;
        if is_slider_tab && plan_ui.menu.Value ~= country_ui.menu.Value
            your_cut = needed_cut(shown_now());
            refresh()
        end
    end

    function percent = needed_cut(index)
        item    = get_item(index);
        percent = item.cut_needed;
    end

    function refresh()
        % both tabs always show the same two slider values
        for ui = [country_ui, plan_ui]
            ui.goal.Value     = goal_share;
            ui.cut.Value      = min(max(your_cut, 0), 12);
            ui.goal_text.Text = sprintf('2050 target:\n%d%% of peak', goal_share);
            ui.cut_text.Text  = sprintf('Your cut:\n%.1f%% per year', your_cut);
            if goal_share == default_goal
                ui.goal_text.FontColor = navy;
            else
                ui.goal_text.FontColor = orange;      % careful: not our normal target
            end
        end
        draw_country()
        draw_path()
    end

    function codes = member_codes(index)
        % the countries in the world (0) or in one region (-1, -2, ...)
        if index == 0
            codes = facts.code;
        elseif region_names(-index) == "European Union"
            codes = facts.code(country_in_eu);
        else
            codes = facts.code(country_region == region_names(-index));
        end
    end

    function item = get_item(index)
        % everything the plots and texts need, for the world, a region or one country
        steps = (0:25)';
        if index <= 0
            % add up all the countries in the group
            codes            = member_codes(index);
            own              = plan(ismember(plan.code, codes), :);
            old_rows         = panel(ismember(panel.iso_code, codes) & panel.year >= first_shown & ~isnan(panel.co2), :);
            new_rows         = future(ismember(future.country, codes), :);
            if index == 0
                item.name    = "The whole world";
                where_words  = '';
            else
                item.name    = region_names(-index);
                where_words  = [' in ', char(item.name)];
                if item.name == "European Union"
                    where_words = ' in the EU';
                end
            end
            item.verdict     = "";
            item.now         = sum(own.now);
            item.peak        = sum(own.peak);
            item.peak_year   = [];
            item.goal        = sum(own.goal);
            item.needed_2032 = sum(own.needed_2032);
            item.v2_2032     = sum(own.v2_2032);
            item.real_years  = (first_shown:2025)';
            item.real_co2    = accumarray(old_rows.year - first_shown + 1, old_rows.co2, [numel(item.real_years), 1]);
            item.v2_years    = (2026:2032)';
            item.v2_co2      = accumarray(new_rows.horizon, new_rows.y_pred, [7, 1]);
            item.lower       = [];
            item.upper       = [];
            item.needed_path = sum(own.now .* (own.goal ./ own.now) .^ (steps' / 25), 1)';
            item.members     = height(own);
            item.off_track   = sum(own.verdict == "off track");
            if item.now >= 2000
                item.unit      = 1000;
                item.unit_text = 'CO2 (billion tonnes)';
                item.as_text   = @big_text;
            else
                item.unit      = 1;
                item.unit_text = 'CO2 (Mt)';
                item.as_text   = @mt_text;
            end
            item.goal_words  = sprintf('every country%s at %d%% of its highest year', where_words, goal_share);
        else
            code             = facts.code(menu_rows(index));
            own              = plan(plan.code == code, :);
            known            = panel(panel.iso_code == code & ~isnan(panel.co2), :);
            history          = sortrows(known(known.year >= first_shown, :), 'year');
            outlook          = sortrows(future(future.country == code, :), 'horizon');
            [~, peak_row]    = max(known.co2);
            item.name        = own.name;
            item.verdict     = own.verdict;
            item.now         = own.now;
            item.peak        = own.peak;
            item.peak_year   = known.year(peak_row);
            item.goal        = own.goal;
            item.needed_2032 = own.needed_2032;
            item.v2_2032     = own.v2_2032;
            item.real_years  = history.year;
            item.real_co2    = history.co2;
            item.v2_years    = outlook.target_year;
            item.v2_co2      = outlook.y_pred;
            item.lower       = outlook.lower;
            item.upper       = outlook.upper;
            item.needed_path = own.now * (own.goal / own.now) .^ (steps / 25);
            item.members     = 1;
            item.off_track   = double(own.verdict == "off track");
            item.unit        = 1;
            item.unit_text   = 'CO2 (Mt)';
            item.as_text     = @mt_text;
            item.goal_words  = sprintf('%d%% of the highest year (%s in %d)', ...
                goal_share, mt_text(own.peak), item.peak_year);
        end
        item.cut_needed = 100 * (1 - (item.goal / item.now) ^ (1 / 25));
        item.your_path  = item.now * (1 - your_cut / 100) .^ steps;
    end

    function show_info(info, item)
        % the two sentences under the sliders
        reached = item.your_path(end);
        if item.cut_needed < 0.01
            goal_line = sprintf('TARGET:  already at or below %s, so it only has to stay there.', item.goal_words);
        else
            goal_line = sprintf('TARGET:  %s = %s in 2050. That needs a cut of %.1f%% every year.', ...
                item.goal_words, item.as_text(item.goal), item.cut_needed);
        end
        if abs(your_cut - item.cut_needed) < 0.01
            cut_line       = sprintf('YOUR CUT:  %.1f%% every year is exactly what is needed.', your_cut);
            info.FontColor = green;
        elseif reached > item.goal
            cut_line       = sprintf('YOUR CUT:  %.1f%% every year only gets to %s (%.0f%% of peak), that is %s too much.', ...
                your_cut, item.as_text(reached), 100 * reached / item.peak, item.as_text(reached - item.goal));
            info.FontColor = orange;
        else
            cut_line       = sprintf('YOUR CUT:  %.1f%% every year gets to %s (%.0f%% of peak), better than the target.', ...
                your_cut, item.as_text(reached), 100 * reached / item.peak);
            info.FontColor = green;
        end
        info.Text = sprintf('%s\n%s', goal_line, cut_line);
    end

    function draw_big(area, item)
        % the same plot in both tabs: real data, v2, needed path, your path, target
        cla(area)
        unit = item.unit;
        if ~isempty(item.lower)
            fill(area, [item.v2_years; flipud(item.v2_years)], [item.lower; flipud(item.upper)] / unit, ...
                blue, 'FaceAlpha', 0.15, 'EdgeColor', 'none', 'DisplayName', '90% band')
        end
        plot(area, item.real_years, item.real_co2 / unit, '-', ...
            'Color', navy, 'LineWidth', 2.5, 'DisplayName', 'real data')
        if ~isempty(item.peak_year) && item.peak_year >= first_shown
            plot(area, item.peak_year, item.peak / unit, 'v', 'MarkerSize', 10, ...
                'MarkerFaceColor', green, 'MarkerEdgeColor', 'w', 'DisplayName', 'highest year')
        end
        plot(area, [2025; item.v2_years], [item.now; item.v2_co2] / unit, '--', ...
            'Color', blue, 'LineWidth', 2.5, 'DisplayName', 'v2 forecast')
        plot(area, 2025:2050, item.needed_path / unit, 'r-', 'LineWidth', 2.5, 'DisplayName', 'needed path')
        if abs(your_cut - item.cut_needed) >= 0.01
            plot(area, 2025:2050, item.your_path / unit, '-.', ...
                'Color', purple, 'LineWidth', 2.5, 'DisplayName', 'your path')
        end
        if item.v2_2032 > item.needed_2032
            plot(area, [2032, 2032], [item.needed_2032, item.v2_2032] / unit, '-', ...
                'Color', orange, 'LineWidth', 4, 'DisplayName', 'the gap')
        end
        yline(area, item.goal / unit, ':', ...
            sprintf('2050 target (%d%% of peak): %s', goal_share, item.as_text(item.goal)), ...
            'Color', green, 'LineWidth', 2.5, 'FontSize', 13, ...
            'LabelHorizontalAlignment', 'center', 'DisplayName', '2050 target')

        xlim(area, [first_shown, 2050])
        ylim(area, [0, 1.1 * max([item.real_co2; item.v2_co2; item.upper]) / unit])
        ylabel(area, item.unit_text)
        if isempty(item.lower)
            title(area, sprintf('%s: %d countries added up', item.name, item.members))
        else
            title(area, [item.name + ": " + item.verdict, ...
                sprintf("in 2032 it needs %s, our 90%% range is %s to %s", mt_text(item.needed_2032), ...
                mt_text(item.lower(end)), mt_text(item.upper(end)))])
        end
        legend(area, 'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 11)
    end

    function draw_country()
        row  = menu_rows(country_ui.menu.Value);
        item = get_item(country_ui.menu.Value);
        show_info(country_ui.info, item)
        draw_big(main_plot, item)

        % the cards
        card_labels{1}.Text = mt_text(item.now);
        card_labels{2}.Text = mt_text(item.v2_2032);
        card_labels{3}.Text = sprintf('%+.1f%%', facts.change(row));
        card_labels{4}.Text = sprintf('#%d of %d', row, n_countries);
        card_labels{5}.Text = sprintf('%.1f tonnes', facts.person(row));
        card_labels{6}.Text = sprintf('%.1f%%', item.cut_needed);
        card_labels{7}.Text = mt_text(item.your_path(end));
        if facts.change(row) < 0
            card_labels{3}.FontColor = blue;
        else
            card_labels{3}.FontColor = orange;
        end

        % growth per year: this is what jumpiness measures
        history = sortrows(panel(panel.iso_code == facts.code(row) & panel.year >= first_shown, :), 'year');
        cla(growth_plot)
        bar(growth_plot, history.year, 100 * history.feat_co2_growth, 'FaceColor', blue, 'EdgeColor', 'none')
        xlim(growth_plot, [first_shown - 1, 2026])
        title(growth_plot, sprintf('Growth per year (%%), jumpiness %.1f%%', facts.wiggle(row)))

        % tonnes per person against the world
        cla(person_plot)
        plot(person_plot, history.year, 1e6 * history.co2 ./ history.population, ...
            '-', 'Color', blue, 'LineWidth', 2)
        plot(person_plot, person_years, world_person, '--', 'Color', grey, 'LineWidth', 1.5)
        xlim(person_plot, [first_shown, 2025])
        title(person_plot, 'Tonnes of CO2 per person')
        legend(person_plot, {char(facts.name(row)), 'world average'}, 'Location', 'best')
    end

    function draw_path()
        item = get_item(plan_ui.menu.Value);
        show_info(plan_ui.info, item)
        draw_big(path_plot, item)

        % the cards
        gap = item.v2_2032 - item.needed_2032;
        plan_labels{1}.Text      = item.as_text(item.now);
        plan_labels{2}.Text      = item.as_text(item.v2_2032);
        plan_labels{3}.Text      = item.as_text(item.needed_2032);
        plan_labels{4}.FontColor = orange;
        if gap > 0
            plan_labels{4}.Text = item.as_text(gap);
        else
            plan_labels{4}.Text = 'no gap';
        end
        plan_labels{6}.Text = sprintf('%.1f%%', item.cut_needed);
        plan_labels{7}.Text = sprintf('%.1f%%', 100 * (1 - min(1, item.goal / item.v2_2032) ^ (1 / 18)));

        if plan_ui.menu.Value <= 0
            plan_titles{5}.Text      = 'Countries off track';
            plan_labels{5}.Text      = sprintf('%d of %d', item.off_track, item.members);
            plan_labels{5}.FontColor = navy;
        else
            plan_titles{5}.Text = 'Verdict for 2050';
            plan_labels{5}.Text = char(item.verdict);
            switch item.verdict
                case "off track"
                    plan_labels{5}.FontColor = track_colors(1, :);
                case "possible"
                    plan_labels{5}.FontColor = [0.70, 0.50, 0.00];
                otherwise
                    plan_labels{5}.FontColor = track_colors(3, :);
            end
        end
    end

    function draw_gap()
        % who the gap comes from: in the chosen region, or in the whole world
        shown_group = min(plan_ui.menu.Value, 0);
        members     = plan(ismember(plan.code, member_codes(shown_group)), :);
        n_bars      = min(10, height(members));
        biggest     = flipud(members(1:n_bars, :));
        group       = "the world";
        if shown_group < 0
            group = region_names(-shown_group);
        end
        cla(gap_plot)
        barh(gap_plot, 1:n_bars, biggest.gap, 'FaceColor', orange, 'EdgeColor', 'none')
        yticks(gap_plot, 1:n_bars)
        yticklabels(gap_plot, cellstr(biggest.name))
        ylim(gap_plot, [0.3, n_bars + 0.7])
        xlabel(gap_plot, 'Mt above the needed path in 2032')
        title(gap_plot, sprintf('Biggest gaps in %s (target: %d%% of peak)', group, goal_share))
    end

    function draw_regions()
        % real data and v2 of every continent, their gaps, and one table with everything
        region_help.Text = sprintf(['Click a region to open it in the Neutrality tab.   ', ...
            'Target: every country at %d%% of its highest year. The EU is also counted in Europe.'], goal_share);
        cla(region_plot)
        numbers   = zeros(n_regions, 8);
        off_track = strings(n_regions, 1);
        real_lines = gobjects(n_regions - 1, 1);
        for r = 1:n_regions
            item = get_item(-r);
            gap  = item.v2_2032 - item.needed_2032;
            in_region = ismember(facts.code, member_codes(-r));
            people    = sum(1e6 * facts.now(in_region) ./ facts.person(in_region));
            numbers(r, :) = [item.members, item.now, item.v2_2032, 100 * (item.v2_2032 / item.now - 1), ...
                1e6 * item.now / people, item.needed_2032, gap, item.cut_needed];
            off_track(r) = sprintf("%d of %d", item.off_track, item.members);
            if r < n_regions
                real_lines(r) = plot(region_plot, item.real_years, item.real_co2 / 1000, '-', ...
                    'Color', region_colors(r, :), 'LineWidth', 2.5);
                plot(region_plot, [2025; item.v2_years], [item.now; item.v2_co2] / 1000, ':', ...
                    'Color', region_colors(r, :), 'LineWidth', 2.5)
            end
        end
        legend(region_plot, real_lines, cellstr(region_names(1:n_regions - 1)), ...
            'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 11)
        xlim(region_plot, [first_shown, 2033])
        ylabel(region_plot, 'CO2 (billion tonnes)')
        title(region_plot, 'CO2 by region (dotted: v2 forecast)')

        % the bars, biggest gap on top
        gaps              = numbers(1:n_regions - 1, 7) / 1000;
        [gaps, gap_order] = sort(gaps);
        cla(region_gap)
        gap_bars       = barh(region_gap, 1:numel(gaps), gaps, 'FaceColor', 'flat', 'EdgeColor', 'none');
        gap_bars.CData = region_colors(gap_order, :);
        yticks(region_gap, 1:numel(gaps))
        yticklabels(region_gap, cellstr(region_names(gap_order)))
        ylim(region_gap, [0.3, numel(gaps) + 0.7])
        xlabel(region_gap, 'Billion tonnes above the needed path in 2032')
        title(region_gap, 'Which region the gap comes from')

        region_table.Data = table(region_names', numbers(:, 1), round(numbers(:, 2)), round(numbers(:, 3)), ...
            round(numbers(:, 4), 1), round(numbers(:, 5), 1), round(numbers(:, 6)), round(numbers(:, 7)), ...
            round(numbers(:, 8), 1), off_track);
    end

    function rows = rank_rows()
        [~, spot_in_plan] = ismember(facts.code, plan.code);
        rows = table(facts.name, round(facts.now, 1), round(facts.later, 1), round(facts.change, 1), ...
            round(facts.person, 1), round(facts.wiggle, 1), ...
            round(plan.cut_needed(spot_in_plan), 1), plan.verdict(spot_in_plan));
    end

    function new_map()
        % every map has its own years
        play_button.Enable = 'on';
        year_slider.Enable = 'on';
        switch map_menu.Value
            case 1
                set_years(1950, 2032, [1950:15:2025, 2032], 2025)
            case 2
                set_years(2026, 2032, 2026:2032, 2032)
            case 3
                play_button.Enable = 'off';
                year_slider.Enable = 'off';
            case 4
                set_years(2025, 2050, 2025:5:2050, 2050)
        end
        draw_map()
    end

    function set_years(first_year, last_year, ticks, start_year)
        year_slider.Limits     = [first_year, last_year];
        year_slider.MajorTicks = ticks;
        year_slider.Value      = start_year;
    end

    function draw_map()
        shown_year = round(year_slider.Value);
        year_v2    = future(future.target_year == shown_year, :);
        switch map_menu.Value
            case 1      % the CO2 of each year: real until 2025, v2 after that
                if shown_year <= 2025
                    year_rows = panel(panel.year == shown_year & ~isnan(panel.co2), :);
                    map_codes = year_rows.iso_code;
                    values    = year_rows.co2;
                    source    = 'real data';
                else
                    map_codes      = latest.iso_code;
                    values         = latest.co2;       % tiny countries have no forecast, they stay the same
                    [has_v2, v2_at] = ismember(map_codes, year_v2.country);
                    values(has_v2) = year_v2.y_pred(v2_at(has_v2));
                    source         = 'v2 forecast';
                end
                show_legend(level_keys, level_names)
                cuts      = level_limits;
                palette   = level_colors;
                map_title = sprintf('%d: %.1f billion tonnes of CO2 (%s)', shown_year, sum(values) / 1000, source);
            case 2      % how much v2 expects each country to change
                map_codes     = year_v2.country;
                [~, facts_at] = ismember(map_codes, facts.code);
                values        = 100 * (year_v2.y_pred ./ facts.now(facts_at) - 1);
                show_legend(step_keys, step_names)
                cuts      = step_limits;
                palette   = step_colors;
                map_title = sprintf('v2 forecast, change from 2025 to %d: %d countries fall, %d rise', ...
                    shown_year, sum(values < 0), sum(values >= 0));
            case 3      % the verdicts of the neutrality tab
                map_codes = plan.code;
                values    = 1 + (plan.verdict == "possible") + 2 * (plan.verdict == "on track");
                show_legend(track_keys, track_names)
                cuts      = [2, 3];
                palette   = track_colors;
                map_title = sprintf('Target %d%% of peak: %d off track, %d possible, %d on track', ...
                    goal_share, sum(values == 1), sum(values == 2), sum(values == 3));
            case 4      % what it would look like if everyone followed their path
                map_codes = plan.code;
                values    = plan.now .* (plan.goal ./ plan.now) .^ ((shown_year - 2025) / 25);
                show_legend(level_keys, level_names)
                cuts      = level_limits;
                palette   = level_colors;
                map_title = sprintf('%d: %.1f billion tonnes if everyone follows the needed path (a goal, not a forecast)', ...
                    shown_year, sum(values) / 1000);
        end
        title(map_plot, map_title)

        [found, value_at] = ismember(shape_code, map_codes);
        for s = 1:n_shapes
            if found(s)
                shapes{s}.FaceColor = palette(1 + sum(values(value_at(s)) >= cuts), :);
            else
                shapes{s}.FaceColor = no_data;
            end
        end
    end

    function show_legend(keys, names)
        legend(map_plot, keys, names, 'Location', 'southoutside', 'Orientation', 'horizontal')
    end

    function play_years()
        play_button.Enable = 'off';
        map_menu.Enable    = 'off';
        years = year_slider.Limits(1):year_slider.Limits(2);
        for movie_year = years
            if ~isvalid(window)
                return
            end
            year_slider.Value = movie_year;
            draw_map()
            drawnow
            if numel(years) < 30
                pause(0.3)          % the short movies would be over too fast
            end
        end
        play_button.Enable = 'on';
        map_menu.Enable    = 'on';
    end

    function open_country(cell_index)
        if isempty(cell_index)
            return
        end
        tabs.SelectedTab = country_tab;
        pick_country(find(menu_rows == cell_index(1, 1)))
    end

    function open_region(cell_index)
        if isempty(cell_index)
            return
        end
        plan_ui.menu.Value = -cell_index(1, 1);
        tabs.SelectedTab   = plan_tab;
        pick_in_plan(-cell_index(1, 1))
    end

    function ui = make_controls(place_in, choices, choice_data, first_choice, when_picked)
        % menu, target slider, cut slider, reset button and the info text of one tab
        bar_grid = uigridlayout(place_in, [1, 6]);
        bar_grid.ColumnWidth     = {220, 110, '1x', 110, '1x', 80};
        bar_grid.Padding         = [0, 0, 0, 0];
        bar_grid.ColumnSpacing   = 18;
        bar_grid.BackgroundColor = light;
        ui.menu      = uidropdown(bar_grid, 'Items', choices, 'ItemsData', choice_data, ...
            'Value', first_choice, 'FontSize', 16, 'ValueChangedFcn', when_picked);
        ui.goal_text = uilabel(bar_grid, 'Text', '', 'FontSize', 14, 'FontWeight', 'bold');
        ui.goal      = uislider(bar_grid, 'Limits', [5, 50], 'Value', default_goal, 'MajorTicks', [5, 10:10:50], ...
            'MinorTicks', [], 'ValueChangedFcn', @(source, ~) new_goal(source.Value));
        ui.cut_text  = uilabel(bar_grid, 'Text', '', 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', purple);
        ui.cut       = uislider(bar_grid, 'Limits', [0, 12], 'Value', 0, 'MajorTicks', 0:2:12, ...
            'MinorTicks', [], 'ValueChangedFcn', @(source, ~) new_cut(source.Value));
        uibutton(bar_grid, 'Text', 'Reset', 'FontSize', 14, ...
            'ButtonPushedFcn', @(~, ~) new_goal(default_goal));
        ui.info      = uilabel(place_in, 'Text', '', 'FontSize', 14, 'FontWeight', 'bold');
    end
end


% ==== small helpers ====

function area = new_axes(parent, row, column)
% a clean white plot in one cell of a grid
area = uiaxes(parent);
area.Layout.Row    = row;
area.Layout.Column = column;
area.FontSize      = 13;
hold(area, 'on')
grid(area, 'on')
end

function [labels, titles] = make_cards(parent, names)
% a row of white cards, gives back the labels of the numbers and of the titles
n_cards = numel(names);
cards   = uigridlayout(parent, [1, n_cards]);
cards.Padding         = [0, 0, 0, 0];
cards.BackgroundColor = [0.95, 0.96, 0.98];
labels  = cell(1, n_cards);
titles  = cell(1, n_cards);
for i = 1:n_cards
    card   = uipanel(cards, 'BackgroundColor', 'w');
    inside = uigridlayout(card, [2, 1]);
    inside.RowHeight       = {20, '1x'};
    inside.Padding         = [12, 6, 6, 6];
    inside.RowSpacing      = 0;
    inside.BackgroundColor = 'w';
    titles{i} = uilabel(inside, 'Text', names{i}, 'FontSize', 12, 'FontColor', [0.45, 0.50, 0.58]);
    labels{i} = uilabel(inside, 'Text', '', 'FontSize', 20, 'FontWeight', 'bold', ...
        'FontColor', [0.04, 0.15, 0.32]);
end
end

function words = big_text(value)
words = sprintf('%.1f billion t', value / 1000);
end

function words = mt_text(value)
if value >= 100
    words = sprintf('%.0f Mt', value);
else
    words = sprintf('%.1f Mt', value);
end
end

function draw_dots(area, labels, values, title_text, axis_text)
% ranked dots, best model on top, ridge v2 in blue
[values, order] = sort(values, 'descend');
labels    = labels(order);
positions = (1:numel(values))';
colors    = repmat([0.65, 0.65, 0.65], numel(values), 1);
is_v2     = labels == "Ridge v2";
colors(is_v2, :) = repmat([0.00, 0.35, 0.75], sum(is_v2), 1);

width = max(values) - min(values);
scatter(area, values, positions, 160, colors, 'filled')
text(area, values + 0.04 * width, positions, compose('%.1f', values), 'FontSize', 13)
yticks(area, positions)
yticklabels(area, cellstr(labels))
xlim(area, [min(values) - 0.15 * width, max(values) + 0.2 * width])
ylim(area, [0.5, numel(values) + 0.5])
title(area, title_text)
xlabel(area, axis_text)
end