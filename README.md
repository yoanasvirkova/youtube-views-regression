# What drives YouTube video views?

Regression analysis of trending YouTube videos in Great Britain and Germany. The question: how well can engagement (likes, dislikes, comments), category and country explain how many views a trending video gets?

Built in R (dplyr, ggplot2) as a university Data Mining course project. Assigned as a group project; I did the full analysis myself.

## Data

[Trending YouTube Video Statistics](https://www.kaggle.com/datasets/datasnaek/youtube-new) (Kaggle), files `GBvideos.csv` and `DEvideos.csv`.

- 79,756 raw trending records → 32,368 unique videos after removing duplicates
- The dataset logs a video once for every day it trends, so the same video appears many times. I kept one record per video (the latest, highest-view one) so that copies of the same video can't end up in both the training and test sets.

The data is not included in this repo. Download it from Kaggle and put the CSVs in `archive/`.

## Approach

1. Merge GB and DE data, remove duplicate videos, map category IDs to names
2. Exploratory analysis: distributions, engagement vs views, views by category
3. Log-transform views, likes, dislikes and comments (all heavily skewed)
4. 70/30 train/test split, then three linear regression models compared against a baseline that always predicts the average

## Results

| Model | Test RMSE (log views) | Test R² |
|---|---|---|
| Baseline (mean) | 1.986 | 0.000 |
| Likes | 1.223 | 0.621 |
| Likes + comments | 1.165 | 0.656 |
| Full (+ dislikes, category, country) | 0.924 | 0.784 |

Test set: 9,711 videos (train: 22,657).

![Likes vs views](plots/likes_views.png)

![Views by category](plots/boxplot_categories.png)

**Key findings:**

- Likes alone explain about 62% of the variation in (log) views. Adding comments helps only a little (66%), because likes and comments move closely together.
- Adding dislikes, category and country raises R² to 0.78. Context matters as well as engagement: the same number of likes means a different number of views depending on the type of video and the country.
- In practical terms, the full model's predictions are typically off by a factor of about 2.5 (e^0.924), compared with about 7 for the baseline (e^1.986).

## Limitations and next steps

- Likes, comments and views are all measured at the same time, so this describes how they relate, not whether early engagement predicts future views. A next step would be to predict views from a video's first day of trending.
- Only trending videos are included, so the results don't generalise to all of YouTube.
- Try non-linear models (random forest, gradient boosting) and features from titles and tags.

## How to run

```r
install.packages(c("dplyr", "ggplot2"))
source("youtube_analysis.R")
```

Plots are saved to `plots/`, metrics to `results.csv`.
