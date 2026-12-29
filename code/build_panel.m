function panel = build_panel(csvFile)

% import the data and save the real countries only

%% 1) Import and keep real countries (your method)
T   = readtable(csvFile);
iso = string(T.iso_code);
no_iso_idx = ismissing(iso) | iso == "";      % aggregates (World, Africa, ...) have no iso code
table_countries = T(~no_iso_idx, :);


table_countries.iso_code = string(table_countries.iso_code);
table_countries = sortrows(table_countries, {'iso_code','year'});








minCountries   = 120;
cols_essential = {'gdp','population','co2'};

valid_mat = ~ismissing(table_countries(:, cols_essential));          % rows x 3, true = value present
[G, yr]   = findgroups(table_countries.year);                        % group id per row + the list of years
all_cols_complete = splitapply(@(x) sum(all(x, 2)), valid_mat, G);   % per year: countries with all three

ok = all_cols_complete >= minCountries;
y0 = min(yr(ok));  y1 = max(yr(ok));
fprintf('Full-coverage window (>= %d countries with gdp+population+co2): %d-%d\n', minCountries, y0, y1);

if ~all(ok(yr >= y0 & yr <= y1))
    warning('Coverage dips below %d countries inside %d-%d.', minCountries, y0, y1);
end




%% 3) Logs
log_co2 = log(table_countries.co2);
log_gdp = log(table_countries.gdp);
log_pop = log(table_countries.population);

% co2 has real zeros and log(0) = -Inf, so turn infinities into NaN
log_co2(isinf(log_co2)) = NaN;
log_gdp(isinf(log_gdp)) = NaN;
log_pop(isinf(log_pop)) = NaN;


%% 4) Features at year t, computed country by country
n_rows      = height(table_countries);
country_id  = findgroups(table_countries.iso_code);   % same number for all rows of one country
n_countries = max(country_id);



% one empty column per feature, filled inside the loop
feat_co2_growth      = nan(n_rows, 1);
feat_co2_growth_lag1 = nan(n_rows, 1);
feat_co2_growth_lag2 = nan(n_rows, 1);
feat_co2_growth_avg5 = nan(n_rows, 1);
feat_pop_growth      = nan(n_rows, 1);
feat_gdp_pc_growth   = nan(n_rows, 1);

feat_co2_growth_lag3 = nan(n_rows, 1);


% more features
feat_pop_growth_avg5    = nan(n_rows, 1);
feat_gdp_pc_growth_avg5 = nan(n_rows, 1);


%jumpiness
feat_volatility = NaN(size(feat_co2_growth));
feat_steadiness = NaN(size(feat_co2_growth));


%more features why not
feat_co2_growth_avg10 = NaN(size(feat_co2_growth));


for c = 1:n_countries
    country_rows = find(country_id == c);
    years        = table_countries.year(country_rows);

    co2_log = log_co2(country_rows);
    gdp_log = log_gdp(country_rows);
    pop_log = log_pop(country_rows);

    % growth = this year's log minus last year's log
    co2_growth = co2_log - value_k_years_ago(years, co2_log, 1);
    gdp_growth = gdp_log - value_k_years_ago(years, gdp_log, 1);
    pop_growth = pop_log - value_k_years_ago(years, pop_log, 1);

    feat_co2_growth(country_rows)      = co2_growth;

    % how jumpy was this country in the last 10 years
    growth      = feat_co2_growth(country_rows);
    past_growth = NaN(numel(years), 10);
    for years_back = 0:9
        past_growth(:, years_back + 1) = value_k_years_ago(years, growth, years_back);
    end
    feat_volatility(country_rows) = std(past_growth, 1, 2, 'omitnan');

    % is the trend steady, or just noise
    average_growth = mean(past_growth, 2, 'omitnan');
    feat_co2_growth_avg10(country_rows) = average_growth;

    feat_steadiness(country_rows) = average_growth ./ (feat_volatility(country_rows) + 0.01);

    feat_co2_growth_lag1(country_rows) = value_k_years_ago(years, co2_growth, 1);
    feat_co2_growth_lag2(country_rows) = value_k_years_ago(years, co2_growth, 2);
    feat_co2_growth_lag3(country_rows) = value_k_years_ago(years, co2_growth, 3);

    feat_co2_growth_avg5(country_rows) = (co2_log - value_k_years_ago(years, co2_log, 5)) / 5;
    feat_pop_growth(country_rows)      = pop_growth;
    feat_gdp_pc_growth(country_rows)   = gdp_growth - pop_growth;


    gdp_pc_log = gdp_log - pop_log;
    feat_pop_growth_avg5(country_rows)    = (pop_log - value_k_years_ago(years, pop_log, 5)) / 5;
    feat_gdp_pc_growth_avg5(country_rows) = (gdp_pc_log - value_k_years_ago(years, gdp_pc_log, 5)) / 5;
end


feat_log_intensity = log_co2 - log_gdp;     % log of co2 per unit of gdp
feat_log_co2_pc    = log_co2 - log_pop;     % log of co2 per person


%more features
feat_log_gdp_pc = log_gdp - log_pop;                       % log of gdp per person
feat_co2_shock  = feat_co2_growth - feat_co2_growth_avg5;  % 1y jump vs 5y trend


%% 5) Targets: how much co2 changes over the next h years (log scale)
max_horizon   = 7;                              % 2018 + 7 = 2025, the last year with data
target_growth = nan(n_rows, max_horizon);       % column h holds horizon h

for c = 1:n_countries
    country_rows = find(country_id == c);
    years        = table_countries.year(country_rows);
    co2_log      = log_co2(country_rows);

    for h = 1:max_horizon
        co2_log_h_years_later = value_k_years_ago(years, co2_log, -h);
        target_growth(country_rows, h) = co2_log_h_years_later - co2_log;
    end
end




%% 6) Assemble the table (all rows kept, nothing dropped)
panel = table_countries(:, {'iso_code', 'country', 'year', 'co2', 'gdp', 'population'});

panel.has_gdp_pop = ~isnan(panel.gdp) & ~isnan(panel.population);
panel.in_window   = panel.year >= y0;          % first year with enough countries

panel.log_co2 = log_co2;
panel.log_gdp = log_gdp;
panel.log_pop = log_pop;

panel.feat_co2_growth      = feat_co2_growth;
panel.feat_co2_growth_lag1 = feat_co2_growth_lag1;
panel.feat_co2_growth_lag2 = feat_co2_growth_lag2;
panel.feat_co2_growth_lag3 = feat_co2_growth_lag3;
panel.feat_co2_growth_avg5 = feat_co2_growth_avg5;
panel.feat_pop_growth      = feat_pop_growth;
panel.feat_gdp_pc_growth   = feat_gdp_pc_growth;
panel.feat_log_intensity   = feat_log_intensity;
panel.feat_log_co2_pc      = feat_log_co2_pc;

%more features%
panel.feat_log_gdp_pc         = feat_log_gdp_pc;
panel.feat_log_co2            = log_co2;                   % alias for clean feat_* naming
panel.feat_pop_growth_avg5    = feat_pop_growth_avg5;
panel.feat_gdp_pc_growth_avg5 = feat_gdp_pc_growth_avg5;
panel.feat_co2_shock          = feat_co2_shock;
%more features%

panel.feat_volatility = feat_volatility; %added volatility
panel.feat_steadiness = feat_steadiness; 
panel.feat_co2_growth_avg10 = feat_co2_growth_avg10;

for h = 1:max_horizon
    column_name = sprintf('target_growth_h%d', h);
    panel.(column_name) = target_growth(:, h);
end
end


function result = value_k_years_ago(years, values, k)
% For each row, return the value from k years earlier in the same country.
% NaN if that year does not exist. A negative k looks forward in time.
result = nan(size(values));
[year_exists, position] = ismember(years - k, years);
result(year_exists) = values(position(year_exists));
end