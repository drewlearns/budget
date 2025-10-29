#!/bin/bash

./generate_month_ledger.sh 11 2025
cat 112025.csv >> ledger.csv
rm 112025.csv
./generate_month_ledger.sh 12 2025
sed -i '' '1d' 122025.csv
cat 122025.csv >> ledger.csv
rm 122025.csv
./generate_month_ledger.sh 01 2026
sed -i '' '1d' 012026.csv
cat 012026.csv >> ledger.csv
rm 012026.csv
./generate_month_ledger.sh 02 2026
sed -i '' '1d' 022026.csv
cat 022026.csv >> ledger.csv
rm 022026.csv
./generate_month_ledger.sh 03 2026
sed -i '' '1d' 032026.csv
cat 032026.csv >> ledger.csv
rm 032026.csv
./generate_month_ledger.sh 04 2026
sed -i '' '1d' 042026.csv
cat 042026.csv >> ledger.csv
rm 042026.csv
./generate_month_ledger.sh 05 2026
sed -i '' '1d' 052026.csv
cat 052026.csv >> ledger.csv
rm 052026.csv
./generate_month_ledger.sh 06 2026
sed -i '' '1d' 062026.csv
cat 062026.csv >> ledger.csv
rm 062026.csv
./generate_month_ledger.sh 07 2026
sed -i '' '1d' 072026.csv
cat 072026.csv >> ledger.csv
rm 072026.csv
./generate_month_ledger.sh 08 2026
sed -i '' '1d' 082026.csv
cat 082026.csv >> ledger.csv
rm 082026.csv
./generate_month_ledger.sh 09 2026
sed -i '' '1d' 092026.csv
cat 092026.csv >> ledger.csv
rm 092026.csv
./generate_month_ledger.sh 10 2026
sed -i '' '1d' 102026.csv
cat 102026.csv >> ledger.csv
rm 102026.csv
./generate_month_ledger.sh 11 2026
sed -i '' '1d' 112026.csv
cat 112026.csv >> ledger.csv
rm 112026.csv
./generate_month_ledger.sh 12 2026
sed -i '' '1d' 122026.csv
cat 122026.csv >> ledger.csv
rm 122026.csv
