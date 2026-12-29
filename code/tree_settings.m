function settings = tree_settings(method)
% The settings each tree model uses. After tuning, change the numbers HERE.

settings = struct();

if method == "bagged"
    settings.tree_counts = 200;     % how many trees
    settings.min_leaf    = 20;       % smallest group of cards in a leaf
    settings.n_features  = 2;       % random features looked at per split
elseif method == "boosted"
    settings.tree_counts = 100;
    settings.min_leaf    = 20;
    settings.max_splits  = 5;
    settings.learn_rate  = 0.03; 
else
    error('method must be "bagged" or "boosted"')
end
end