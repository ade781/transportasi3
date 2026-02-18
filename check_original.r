library(readr)

data <- read.csv('tj180.csv', stringsAsFactors = FALSE)

cat('Sample ORIGINAL tapInTime & tapOutTime:\n')
print(head(data[c('tapInTime', 'tapOutTime')], 10))

cat('\n\nData types:\n')
print(sapply(data[c('tapInTime', 'tapOutTime')], class))
