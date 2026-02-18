# ===================================================================
# STEP 5: HOUR CATEGORIZATION, TRIP DURATION, WEEKDAY
# ===================================================================
# Update tj180_cleaned.csv dengan:
#   - hour_category: Pagi (05-09), Siang (09-14), Sore (14-18), Malam (18-22)
#   - trip_duration_min: durasi perjalanan dalam menit
#   - weekday: Hari dalam seminggu (Monday-Sunday)
#   - day_type: Weekday atau Weekend
# ===================================================================

library(dplyr)
library(lubridate)
library(readr)

data <- read_csv("tj180_cleaned.csv", show_col_types = FALSE)

data <- data %>%
    mutate(
        jam_in = hour(tapInTime_24h),
        hour_category = case_when(
            jam_in >= 5 & jam_in < 9 ~ "Pagi",
            jam_in >= 9 & jam_in < 14 ~ "Siang",
            jam_in >= 14 & jam_in < 18 ~ "Sore",
            jam_in >= 18 & jam_in <= 22 ~ "Malam"
        ),
        trip_duration_min = if_else(
            tapInDate == tapOutDate,
            as.numeric(difftime(
                as.POSIXct(paste(tapOutDate, tapOutTime_24h)),
                as.POSIXct(paste(tapInDate, tapInTime_24h)),
                units = "mins"
            )),
            NA_real_
        ),
        weekday = wday(tapInDate, label = TRUE, abbr = FALSE),
        day_type = if_else(
            wday(tapInDate) %in% c(1, 7),
            "Weekend",
            "Weekday"
        )
    ) %>%
    select(-jam_in)

write_csv(data, "tj180_cleaned.csv")
cat("✓ Step 5 complete:", nrow(data), "records | Kolom:", ncol(data), "\n")
