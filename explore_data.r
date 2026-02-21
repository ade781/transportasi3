library(readr)
library(dplyr, warn.conflicts = FALSE)

raw <- read_csv("tj180.csv", show_col_types = FALSE)

# Missing
miss <- colSums(is.na(raw))
cat("MISSING:\n")
for (n in names(miss[miss > 0])) cat(n, ":", miss[n], "\n")

# Unique
cat("\nUNIQUE payCardID:", n_distinct(raw[["payCardID"]]))
cat("\nUNIQUE corridorID:", n_distinct(raw[["corridorID"]]))
cat("\nUNIQUE tapInStopsName:", n_distinct(raw[["tapInStopsName"]]))

# payAmount
cat("\npayAmount:", paste(sort(unique(raw[["payAmount"]])), collapse = ", "))

# Direction values
cat("\ndirection:", paste(sort(unique(raw[["direction"]])), collapse = ", "))

# Date parsing
raw[["date"]] <- as.Date(raw[["tapInTime"]], format = "%m/%d/%Y")
cat("\nDate range:", as.character(min(raw[["date"]], na.rm = TRUE)), "to", as.character(max(raw[["date"]], na.rm = TRUE)))

# Multi-trip analysis: same card same day
trips_per_day <- raw %>%
    group_by(payCardID, date) %>%
    summarise(n_trips = n(), .groups = "drop")
cat("\n\nTrips per card per day:\n")
print(table(trips_per_day[["n_trips"]]))

# Birth year -> age in 2023
raw[["age"]] <- 2023 - raw[["payCardBirthDate"]]
cat("\n\nAge distribution:\n")
print(summary(raw[["age"]]))
cat("Age <= 18 (student-age):", sum(raw[["age"]] <= 18), "(", round(sum(raw[["age"]] <= 18) / nrow(raw) * 100, 1), "%)\n")
cat("Age 19-60 (worker-age):", sum(raw[["age"]] > 18 & raw[["age"]] <= 60), "(", round(sum(raw[["age"]] > 18 & raw[["age"]] <= 60) / nrow(raw) * 100, 1), "%)\n")
cat("Age > 60 (elderly):", sum(raw[["age"]] > 60), "(", round(sum(raw[["age"]] > 60) / nrow(raw) * 100, 1), "%)\n")

# What times do student-age people tap out?
cat("\nStudent-age tapOut hour distribution:\n")
raw[["tapOut_dt"]] <- as.POSIXct(raw[["tapOutTime"]], format = "%m/%d/%Y %H:%M")
raw[["tapOut_h"]] <- as.numeric(format(raw[["tapOut_dt"]], "%H")) + as.numeric(format(raw[["tapOut_dt"]], "%M")) / 60
students <- raw %>% filter(age <= 18)
cat("N students:", nrow(students), "\n")
cat("TapOut before 7am:", sum(students[["tapOut_h"]] < 7, na.rm = TRUE), "\n")
cat("TapOut 7-9am:", sum(students[["tapOut_h"]] >= 7 & students[["tapOut_h"]] < 9, na.rm = TRUE), "\n")

# Weekday vs Weekend
raw[["weekday"]] <- as.integer(format(raw[["date"]], "%u"))
cat("\nWeekday distribution:\n")
print(table(raw[["weekday"]]))
cat("Weekday (Mon-Fri):", sum(raw[["weekday"]] <= 5), "\n")
cat("Weekend (Sat-Sun):", sum(raw[["weekday"]] > 5), "\n")

# Round-trip detection: same payCardID, same day, >= 2 trips
round_trips <- trips_per_day %>% filter(n_trips >= 2)
cat("\nCards with 2+ trips same day:", nrow(round_trips), "\n")
cat("Trips from these cards:", sum(round_trips[["n_trips"]]), "\n")
