library(dplyr)

# The mean score of each class, best first.
class_means <- function(scores, minimum = 10, ...) {
  means <- scores |>
    filter(!is.na(score)) |>
    group_by(class) |>
    summarise(
      n = n(),
      mean = mean(score, ...),
      .groups = "drop"
    ) |>
    filter(n >= minimum)

  if (nrow(means) == 0) {
    warning("No class has enough scores")
    return(means)
  } else if (anyNA(means$mean)) {
    stop("A mean is missing")
  }

  means[order(-means$mean), ]
}

grade <- function(score) {
  switch(
    findInterval(score, c(50, 70, 90)) + 1,
    "fail",
    "pass",
    "good",
    "excellent"
  )
}

for (file in list.files("data", pattern = "\\.csv$", full.names = TRUE)) {
  scores <- read.csv(file)
  scores$grade <- vapply(scores$score, grade, character(1))
  print(class_means(scores))
}

model <- tryCatch(
  lm(score ~ hours + class, data = scores),
  error = function(e) {
    message("No model: ", conditionMessage(e))
    NULL
  }
)
