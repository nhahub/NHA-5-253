# Dollar Crisis Analysis Project

Analysis of the Egyptian pound against the US dollar (Jan 2015 - Jun 2026) using Excel, SQL Server and Power BI.
Graduation project - DEPI (Digital Egypt Pioneers Initiative), Data Analysis track, Round 5.

**Instructor:** Eng. Abdelrahman Elfarsy

## Team
| Member | Role |
|---|---|
| Malak Emad Kamal Soltan | Team Lead, Documentation, Data Cleaning, Data Modeling, SQL Insights |
| Romysaa Khalid Abdelmajed Asfour | Data Collection, Power BI Dashboard, Insights |
| Malak Ibrahim Abdelmomean Mohammed | SQL Insights |
| Radwa Essam Eldin Said Hashkeel | Power BI Dashboard, Insights |
| Israa El Husseini Mohamed Al Afify | Data Collection, Power BI Dashboard, Insights |
| Maryam Mohammad Ebraheem Eldosoky Hegazy | Power BI Dashboard, Insights |

## Project question
Why did the dollar rise from about 7 to about 50 Egyptian pounds, and what did this do to the economy?

## Repository structure
| Folder | Content |
|---|---|
| 01_Project_Source_Code | SQL script, Power BI file (.pbix), DAX measures, theme, and the Excel data |
| 02_Presentation | Project presentation |
| 03_Infographic | Project infographic |
| 04_Project_Documentation | Proposal, literature review, requirements gathering, project plan (Gantt), project documentation, use case and low fidelity UI diagrams |

## Data model
Star schema with 7 tables:
- Dimensions: Dim_Date, Dim_Event, Dim_Indicator, Dim_Period, Dim_Source
- Facts: Fact_Indicators (yearly indicators), Fact_Monthly_FX (monthly official and parallel rates)

The column data_origin marks each value as REAL, REAL_RECALL or SIMULATED.
Most monthly rates and the whole parallel market series are simulated; most yearly indicators come from documented sources (see Dim_Source).

## System requirements
| Item | Requirement |
|---|---|
| Operating system | Windows 10 or 11 (Power BI Desktop runs on Windows) |
| Hardware | 8 GB RAM recommended, about 1 GB free disk space |
| Database | SQL Server (Express edition is enough) and SQL Server Management Studio (SSMS) |
| Dashboard | Power BI Desktop (latest version, free) |
| Data file | Microsoft Excel to open the data workbook |
| Optional | A PDF viewer for the exported dashboard pages |

## Installation
1. Download or clone this repository.
2. Install SQL Server (Express) and SSMS, and Power BI Desktop, if they are not installed.
3. Keep the folder structure as it is, so the file paths in this guide match.

## Configuration
- **SQL Server:** the script creates a new database named DollarCrisisDB, so no manual database setup is needed. Use an account that has permission to create databases (for example, Windows authentication on your local instance).
- **Power BI:** the report reads its data from the Excel file or from DollarCrisisDB. If Power BI asks for a data source, open **Transform data, Data source settings** and point it to your own server name (or to the Excel file in 01_Project_Source_Code/Data).
- **Theme:** DollarCrisis_PowerBI_Theme.json is applied from **View, Themes, Browse for themes**.

## Execution guide
**1. Build the database**
1. Open SQL Server Management Studio and connect to your server.
2. Open 01_Project_Source_Code/SQL/Dollar_Crisis_SQL_All.sql.
3. Press **Execute**. The script creates DollarCrisisDB, creates the 7 tables with primary and foreign keys, loads the data, and runs the KPIs and queries (Student 1: pages 1-2, Student 2: pages 3-4).
4. Check the results: the row counts should be 138, 14, 13, 21, 18, 139, 138 for Dim_Date, Dim_Event, Dim_Indicator, Dim_Period, Dim_Source, Fact_Indicators, Fact_Monthly_FX.
5. To run one query only, highlight it fully (for query 6, start from the line WITH fx AS () and press Execute.

**2. Open the dashboard**
1. Open 01_Project_Source_Code/Power_BI/Dollar_Crisis_Analysis_Project.pbix in Power BI Desktop.
2. Press **Refresh** on the Home tab if you changed the data.
3. Use the page tabs at the bottom to move between the four pages, and the slicers to filter.
**3. Add the DAX measures (only if you rebuild the report)**
Copy the measures from 01_Project_Source_Code/Power_BI/DAX_Measures into a table named _Measures.

There is no API and no deployed web version; the deliverables are the files in this repository.

## Power BI dashboard (4 pages)
1. Overview - how far the dollar went and when the big jumps happened
2. Drivers - reserves, dollar inflows, external debt and foreign investment
3. Impact - inflation vs growth, GDP in dollars vs pounds
4. Parallel & Policy - parallel market gap and interest rate path

Open Dollar_Crisis_Analysis_Project.pbix with Power BI Desktop. The theme file and DAX measures are included.

## Key insights
- The pound lost value in steps linked to floats and devaluations, from 7.18 to 50.75 (about +607%).
- Inflation was higher than real GDP growth in every year from 2015 to 2025.
- GDP fell in dollars (476.8 to 365.3 bn, 2022 to 2025) but rose in pounds because of the exchange rate.
- The parallel market gap narrowed after the March 2024 float (55.5% to 2.4%, simulated series).
- Remittances are the main source of dollars; Suez Canal income fell about 62% from its peak.

## Limitations
- Monthly rates and the parallel market series are simulated.
- Data ends in June 2026.
- Results describe what happened together; they do not prove cause and effect.
