Hey if you'd like to use this, here are the steps you should use:

1. just import the example.seed.csv file to https://sheets.new 
2. After you import it, update all the fields for your current incomes/bills, their frequencies. Do not include 1-time expenses, you can add them to your ledger later.
3. After you have completely updated the google sheet with your incomes/bills, download it as a .csv and add it back to this directory as `seed.csv`
4. Now run: `./6months.sh` and it will spit out a ledger.csv file which you can then upload to your google sheet as a new sheet.
5. Go to your ledger sheet and add a column on the far left - insert check boxes - you will use this to mark when some transaction has happened.
6. Add a new colum on the right of all your data
7. In the new column, name it "running total"
8. Add a new row below row 1
9. In the new row 2 you just created, call it "starting balance" and add your current bank account balance in the `PAYMENT_AMOUNT` field.
10. Add custom formating rules on your `running total` column where anything less than or equal to 0.0 is red, anything between 1500 and 0.001 is yellow, and anything above 1500 is green.
11. Add custom formating rules on your "PAYMENT_AMOUNT" column where it'll turn green if the amount is >0.01 (easy way to see paydays/paychecks).
12. In the running total column, add a formula for row 3 that is `=sum(H2+E3)`
13. In that newly created cell that show you your current running total, if you click that cell, there will be a dot on the bottom right of the cell. Click and drag that cell allllllllll the way to the bottom of the spreadsheet, (at least like row 1000)
14. Now you can hide unecessary columns, but I'd recommend using the `PAYOFF_AMOUNT` column as a guide to paying things off when the bill comes up.


When you pay your bills or add new rows for purchases, you'll be able to see the `running total` column potentially change from green to yellow or red, if this happens you will know when you are going to overdraft and can move things around or pay things late as applicable.
I hope this helps!