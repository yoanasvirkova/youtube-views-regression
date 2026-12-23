
# What drives YouTube video views?
# Trending videos in Great Britain and Germany
# Data: Kaggle "Trending YouTube Video Statistics" (GBvideos.csv, DEvideos.csv)

library(ggplot2)
library(dplyr)

dir.create("plots", showWarnings = FALSE)

# ---------------------------------------------------------
# 1. Load data
# ---------------------------------------------------------
gb <- read.csv("archive/GBvideos.csv", fileEncoding = "UTF-8")
de <- read.csv("archive/DEvideos.csv", fileEncoding = "UTF-8")
gb$country <- "GB"
de$country <- "DE"

raw <- rbind(gb, de)
cat("Raw trending records:", nrow(raw), "\n")

# ---------------------------------------------------------
# 2. Remove duplicates
# The dataset has one row per video per day it was trending,
# so the same video appears many times. Keep each video once,
# using its last (highest-view) record. Without this, copies of
# the same video end up in both train and test and inflate results.
# ---------------------------------------------------------
data <- raw %>%
  group_by(video_id) %>%
  slice_max(views, n = 1, with_ties = FALSE) %>%
  ungroup()

cat("Unique videos:", nrow(data), "\n")

# ---------------------------------------------------------
# 3. Category names
# ---------------------------------------------------------
data$category_name <- recode(as.character(data$category_id),
                             "1"  = "Film & Animation",  "2"  = "Autos & Vehicles",
                             "10" = "Music",             "15" = "Pets & Animals",
                             "17" = "Sports",            "19" = "Travel & Events",
                             "20" = "Gaming",            "22" = "People & Blogs",
                             "23" = "Comedy",            "24" = "Entertainment",
                             "25" = "News & Politics",   "26" = "Howto & Style",
                             "27" = "Education",         "28" = "Science & Technology",
                             "29" = "Nonprofits & Activism", "43" = "Shows"
)

# Group very small categories so every category appears in both train and test
small <- names(which(table(data$category_name) < 30))
data$category_name[data$category_name %in% small] <- "Other"
data$category_name <- factor(data$category_name)

# ---------------------------------------------------------
# 4. Log transform
# Views, likes and comments are extremely skewed (a few videos have
# hundreds of millions of views), so the models use log(1 + x).
# ---------------------------------------------------------
data <- data %>%
  mutate(
    log_views    = log1p(views),
    log_likes    = log1p(likes),
    log_dislikes = log1p(dislikes),
    log_comments = log1p(comment_count)
  )

data_model <- data %>%
  select(log_views, log_likes, log_dislikes, log_comments, category_name, country) %>%
  na.omit()

# ---------------------------------------------------------
# 5. Exploratory plots
# ---------------------------------------------------------
p <- ggplot(data, aes(x = views)) +
  geom_histogram(bins = 40, fill = "steelblue") +
  scale_x_log10() +
  labs(title = "Distribution of views (log scale)", x = "Views", y = "Videos")
ggsave("plots/hist_views.png", p, width = 7, height = 4)
print(p)

p <- ggplot(data, aes(x = likes + 1, y = views + 1)) +
  geom_point(alpha = 0.2, color = "darkgreen") +
  scale_x_log10() + scale_y_log10() +
  labs(title = "Likes vs views (log-log)", x = "Likes", y = "Views")
ggsave("plots/likes_views.png", p, width = 7, height = 4)
print(p)

p <- ggplot(data, aes(x = comment_count + 1, y = views + 1)) +
  geom_point(alpha = 0.2, color = "purple") +
  scale_x_log10() + scale_y_log10() +
  labs(title = "Comments vs views (log-log)", x = "Comments", y = "Views")
ggsave("plots/comments_views.png", p, width = 7, height = 4)
print(p)

p <- ggplot(data, aes(x = reorder(category_name, views, FUN = median), y = views)) +
  geom_boxplot() +
  scale_y_log10() +
  coord_flip() +
  labs(title = "Views by category (log scale)", x = NULL, y = "Views")
ggsave("plots/boxplot_categories.png", p, width = 7, height = 5)
print(p)

# ---------------------------------------------------------
# 6. Correlations (on log scale)
# ---------------------------------------------------------
print(round(cor(data_model[, c("log_views", "log_likes", "log_dislikes", "log_comments")]), 3))

# ---------------------------------------------------------
# 7. Train/test split
# ---------------------------------------------------------
set.seed(123)
train_index <- sample(seq_len(nrow(data_model)), size = floor(0.7 * nrow(data_model)))
train <- data_model[train_index, ]
test  <- data_model[-train_index, ]

# ---------------------------------------------------------
# 8. Models
# ---------------------------------------------------------
model1 <- lm(log_views ~ log_likes, data = train)
model2 <- lm(log_views ~ log_likes + log_comments, data = train)
model3 <- lm(log_views ~ log_likes + log_dislikes + log_comments + category_name + country,
             data = train)

summary(model3)

# ---------------------------------------------------------
# 9. Evaluation on the test set
# Baseline = always predict the average log views from train.
# ---------------------------------------------------------
evaluate <- function(pred, actual) {
  rmse <- sqrt(mean((actual - pred)^2))
  r2   <- 1 - sum((actual - pred)^2) / sum((actual - mean(actual))^2)
  c(RMSE = rmse, R2 = r2)
}

baseline <- rep(mean(train$log_views), nrow(test))

results <- rbind(
  "Baseline (mean)"                 = evaluate(baseline, test$log_views),
  "Model 1: likes"                  = evaluate(predict(model1, test), test$log_views),
  "Model 2: likes + comments"       = evaluate(predict(model2, test), test$log_views),
  "Model 3: full (+ category, country)" = evaluate(predict(model3, test), test$log_views)
)

results <- round(results, 3)
print(results)
write.csv(results, "results.csv")

