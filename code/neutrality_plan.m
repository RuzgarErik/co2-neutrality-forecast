function plan = neutrality_plan(panel, future, leftover)
% The path to 2050 for every country, and who is behind.
% One rule for everyone: by 2050, emit only a small share of your highest year ever.
%   leftover = that share, 0.20 means "80% below your peak"

if nargin < 3
    leftover = 0.20;
end

latest     = panel(panel.year == 2025 & ~isnan(panel.co2), :);
last_step  = future(future.horizon == 7, :);                 % the 2032 forecasts
[~, place] = ismember(last_step.country, latest.iso_code);

% the highest year ever of each country
known             = panel(~isnan(panel.co2), :);
[groups, codes]   = findgroups(known.iso_code);
highest           = splitapply(@max, known.co2, groups);
[~, peak_place]   = ismember(last_step.country, codes);

plan             = table();
plan.code        = last_step.country;
plan.name        = string(latest.country(place));
plan.now         = latest.co2(place);
plan.peak        = highest(peak_place);
plan.goal        = min(leftover * plan.peak, plan.now);      % already below: just stay there

% the same % cut every year, from 2025 to 2050
yearly           = (plan.goal ./ plan.now) .^ (1 / 25);
plan.cut_needed  = 100 * (1 - yearly);
plan.needed_2032 = plan.now .* yearly .^ 7;
plan.v2_2032     = last_step.y_pred;
plan.gap         = plan.v2_2032 - plan.needed_2032;          % how far off in 2032

% if they follow v2 until 2032, how hard is the rest?
plan.cut_if_wait = 100 * (1 - min(1, plan.goal ./ plan.v2_2032) .^ (1 / 18));

plan.verdict = repmat("possible", height(plan), 1);
plan.verdict(plan.needed_2032 < last_step.lower)  = "off track";
plan.verdict(plan.needed_2032 >= plan.v2_2032)    = "on track";
plan = sortrows(plan, 'gap', 'descend');
end