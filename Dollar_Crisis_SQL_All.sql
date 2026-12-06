USE master;
GO
IF DB_ID('DollarCrisisDB') IS NOT NULL
BEGIN
    ALTER DATABASE DollarCrisisDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DollarCrisisDB;
END
GO
CREATE DATABASE DollarCrisisDB;
GO
USE DollarCrisisDB;
GO

CREATE TABLE Dim_Source (
    source_key   NVARCHAR(5)   NOT NULL PRIMARY KEY,
    source_name  NVARCHAR(200) NOT NULL,
    source_type  NVARCHAR(60)  NULL,
    url          NVARCHAR(400) NULL,
    used_for     NVARCHAR(200) NULL
);
GO

CREATE TABLE Dim_Date (
    date_key       INT          NOT NULL PRIMARY KEY,
    month_start    DATE         NOT NULL UNIQUE,
    [year]         INT          NOT NULL,
    [quarter]      NVARCHAR(2)  NOT NULL,
    month_num      INT          NOT NULL CHECK (month_num BETWEEN 1 AND 12),
    month_name_en  NVARCHAR(10) NOT NULL,
    month_name_ar  NVARCHAR(20) NULL,
    fiscal_year    NVARCHAR(10) NOT NULL,
    fiscal_quarter NVARCHAR(3)  NOT NULL
);
GO

CREATE TABLE Dim_Period (
    period_key   NVARCHAR(12) NOT NULL PRIMARY KEY,
    period_type  NVARCHAR(30) NOT NULL,
    period_label NVARCHAR(20) NOT NULL,
    start_date   DATE         NOT NULL,
    end_date     DATE         NOT NULL,
    ref_year     INT          NOT NULL,
    CHECK (end_date > start_date)
);
GO

CREATE TABLE Dim_Indicator (
    indicator_key     NVARCHAR(6)   NOT NULL PRIMARY KEY,
    indicator_code    NVARCHAR(30)  NOT NULL UNIQUE,
    indicator_name_en NVARCHAR(100) NOT NULL,
    indicator_name_ar NVARCHAR(100) NULL,
    category          NVARCHAR(30)  NULL,
    unit              NVARCHAR(40)  NULL,
    period_basis      NVARCHAR(20)  NULL,
    definition_note   NVARCHAR(200) NULL
);
GO

CREATE TABLE Dim_Event (
    event_key           NVARCHAR(4)   NOT NULL PRIMARY KEY,
    event_date          DATE          NOT NULL,
    event_name_en       NVARCHAR(200) NOT NULL,
    event_name_ar       NVARCHAR(200) NULL,
    event_type          NVARCHAR(30)  NOT NULL,
    rate_before_egp_usd DECIMAL(8,2)  NULL,
    rate_after_egp_usd  DECIMAL(8,2)  NULL,
    data_origin         NVARCHAR(20)  NOT NULL
        CHECK (data_origin IN ('REAL','REAL_RECALL','SIMULATED')),
    source_key          NVARCHAR(5)   NULL,
    CONSTRAINT FK_Event_Source FOREIGN KEY (source_key) REFERENCES Dim_Source(source_key)
);
GO

CREATE TABLE Fact_Indicators (
    fact_id       INT           NOT NULL PRIMARY KEY,
    period_key    NVARCHAR(12)  NOT NULL,
    indicator_key NVARCHAR(6)   NOT NULL,
    [value]       DECIMAL(12,4) NOT NULL,
    data_origin   NVARCHAR(20)  NOT NULL
        CHECK (data_origin IN ('REAL','REAL_RECALL','SIMULATED')),
    source_key    NVARCHAR(5)   NULL,
    note          NVARCHAR(200) NULL,
    CONSTRAINT FK_FI_Period    FOREIGN KEY (period_key)    REFERENCES Dim_Period(period_key),
    CONSTRAINT FK_FI_Indicator FOREIGN KEY (indicator_key) REFERENCES Dim_Indicator(indicator_key),
    CONSTRAINT FK_FI_Source    FOREIGN KEY (source_key)    REFERENCES Dim_Source(source_key),
    CONSTRAINT UQ_FI_PeriodIndicator UNIQUE (period_key, indicator_key)
);
GO

CREATE TABLE Fact_Monthly_FX (
    date_key                  INT           NOT NULL PRIMARY KEY,
    month_start               DATE          NOT NULL,
    official_rate_egp_per_usd DECIMAL(8,2)  NOT NULL CHECK (official_rate_egp_per_usd > 0),
    parallel_rate_egp_per_usd DECIMAL(8,2)  NOT NULL CHECK (parallel_rate_egp_per_usd > 0),
    parallel_gap_pct          DECIMAL(10,6) NULL,
    official_mom_change_pct   DECIMAL(10,6) NULL,
    origin_official           NVARCHAR(20)  NOT NULL
        CHECK (origin_official IN ('REAL','REAL_RECALL','SIMULATED')),
    origin_parallel           NVARCHAR(20)  NOT NULL
        CHECK (origin_parallel IN ('REAL','REAL_RECALL','SIMULATED')),
    event_key                 NVARCHAR(4)   NULL,
    note                      NVARCHAR(200) NULL,
    CONSTRAINT FK_FX_Date  FOREIGN KEY (date_key)  REFERENCES Dim_Date(date_key),
    CONSTRAINT FK_FX_Event FOREIGN KEY (event_key) REFERENCES Dim_Event(event_key)
);
GO

USE DollarCrisisDB;
GO

INSERT INTO Dim_Source (source_key, source_name, source_type, url, used_for)
VALUES
    (N'S01', N'CBE – External Position of the Egyptian Economy (Vol. 88)', N'Primary (official, mirrored)', N'https://en.amwalalghad.com/wp-content/uploads/2025/08/External-Position-88.pdf', N'Year-end FX, reserves, external debt Dec-2024'),
    (N'S02', N'FRED / World Bank – Exchange Rate (market + estimated) for Egypt', N'Secondary (official data portal)', N'https://fred.stlouisfed.org/data/XRNCUSEGA618NRUG', N'Annual average EGP/USD 2015–2023'),
    (N'S03', N'Focus Economics (Macrobond) – Egypt exchange rate / reserves / policy rate', N'Secondary (aggregator)', N'https://www.focus-economics.com/country-indicator/egypt/exchange-rate', N'End-of-period EGP/USD 2021–2025; policy rate'),
    (N'S04', N'Ahram Online – CBE devalues pound on 6 March 2024 (30.9 → 49.56)', N'Secondary (news)', N'https://english.ahram.org.eg/NewsContent/3/12/537516/Business/Economy/Egyptian-pound-exchange-rate-declines-by--to-recor.aspx', N'March-2024 float event'),
    (N'S05', N'World Bank CPI inflation (annual avg) via Macrotrends', N'Secondary (World Bank mirror)', N'https://www.macrotrends.net/global-metrics/countries/egy/egypt/inflation-rate-cpi', N'Annual CPI inflation 2015–2025'),
    (N'S06', N'World Bank WDI – GDP current US$ via GeoRank', N'Secondary (World Bank mirror)', N'https://georank.org/economy/egypt', N'GDP (US$) 2015–2025'),
    (N'S07', N'Real GDP growth via MeasuredWorld (World Bank / IMF)', N'Secondary (aggregator)', N'https://measuredworld.com/countries/egypt/economy/gdp', N'Real GDP growth 2015–2025'),
    (N'S08', N'CBE – Remittances of Egyptians abroad (via Egypt Independent / Weetracker / Egypt Today)', N'Secondary (news citing CBE)', N'https://www.egyptindependent.com/?p=2810015', N'Remittances by fiscal year'),
    (N'S09', N'Suez Canal Authority revenue (via Business Today Egypt / Hellenic Shipping News / Asharq Al-Awsat)', N'Secondary (news citing SCA)', N'https://businesstodayegypt.com/amp/1/3138/Suez-Canal-records-historic-high-as-revenues-reach-9-4B', N'Suez Canal revenue FY2015/16–FY2023/24'),
    (N'S10', N'CBE Balance of Payments FY2024/25 (via Zawya / Business Today Egypt)', N'Secondary (news citing CBE)', N'https://www.zawya.com/en/economy/north-africa/egypt-sees-21bln-bop-deficit-in-fy24-25-cbe-rnlijsls', N'Suez receipts (BoP basis) and tourism FY2024/25'),
    (N'S11', N'CBE tourism revenues by fiscal year (via Ahram Online / Egypt Independent / MEES)', N'Secondary (news citing CBE)', N'https://english.ahram.org.eg/NewsContent/1/1238/509648/Egypt/Tourism/Egypt%E2%80%99s-tourism-revenues-hit-a-record--bln-in-FY-.aspx', N'Tourism revenue FY2017/18–FY2023/24'),
    (N'S12', N'CBE External Debt (via Arab Finance / Amwal Al Ghad / Daily News Egypt)', N'Secondary (news citing CBE)', N'https://arabfinance.com/en/News/newdetails/33905', N'External debt at end-June'),
    (N'S13', N'CBE Net International Reserves (via Invest-Gate / Zawya / Business Today Egypt)', N'Secondary (news citing CBE)', N'https://invest-gate.me/tag/foreign-reserves/', N'Net international reserves'),
    (N'S14', N'CBE Monetary Policy Committee decisions (via Enterprise / Bankygate / Focus Economics)', N'Secondary (news citing CBE)', N'https://www.bankygate.com/60137', N'Overnight deposit rate'),
    (N'S15', N'IMF COFER (data.imf.org) + NY Fed Liberty Street Economics', N'Primary / Research', N'https://data.imf.org/en/news/4225global', N'US dollar share of allocated global reserves'),
    (N'S16', N'Net FDI inflows – World Bank mirror (StatHub)', N'Secondary (World Bank mirror)', N'https://stathub-ap1.pages.dev/economy/eg', N'FDI 2020–2024'),
    (N'S17', N'Widely published figures recalled by Claude (NOT re-verified in this session)', N'Recall – verify before use', NULL, N'All rows flagged REAL_RECALL'),
    (N'S18', N'Claude simulation / interpolation between verified anchor points', N'Simulated – do not cite as official', NULL, N'All rows flagged SIMULATED');

GO

INSERT INTO Dim_Date (date_key, month_start, year, quarter, month_num, month_name_en, month_name_ar, fiscal_year, fiscal_quarter)
VALUES
    (20150101, '2015-01-01', 2015, N'Q1', 1, N'Jan', N'يناير', N'FY2014/15', N'FQ3'),
    (20150201, '2015-02-01', 2015, N'Q1', 2, N'Feb', N'فبراير', N'FY2014/15', N'FQ3'),
    (20150301, '2015-03-01', 2015, N'Q1', 3, N'Mar', N'مارس', N'FY2014/15', N'FQ3'),
    (20150401, '2015-04-01', 2015, N'Q2', 4, N'Apr', N'أبريل', N'FY2014/15', N'FQ4'),
    (20150501, '2015-05-01', 2015, N'Q2', 5, N'May', N'مايو', N'FY2014/15', N'FQ4'),
    (20150601, '2015-06-01', 2015, N'Q2', 6, N'Jun', N'يونيو', N'FY2014/15', N'FQ4'),
    (20150701, '2015-07-01', 2015, N'Q3', 7, N'Jul', N'يوليو', N'FY2015/16', N'FQ1'),
    (20150801, '2015-08-01', 2015, N'Q3', 8, N'Aug', N'أغسطس', N'FY2015/16', N'FQ1'),
    (20150901, '2015-09-01', 2015, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2015/16', N'FQ1'),
    (20151001, '2015-10-01', 2015, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2015/16', N'FQ2'),
    (20151101, '2015-11-01', 2015, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2015/16', N'FQ2'),
    (20151201, '2015-12-01', 2015, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2015/16', N'FQ2'),
    (20160101, '2016-01-01', 2016, N'Q1', 1, N'Jan', N'يناير', N'FY2015/16', N'FQ3'),
    (20160201, '2016-02-01', 2016, N'Q1', 2, N'Feb', N'فبراير', N'FY2015/16', N'FQ3'),
    (20160301, '2016-03-01', 2016, N'Q1', 3, N'Mar', N'مارس', N'FY2015/16', N'FQ3'),
    (20160401, '2016-04-01', 2016, N'Q2', 4, N'Apr', N'أبريل', N'FY2015/16', N'FQ4'),
    (20160501, '2016-05-01', 2016, N'Q2', 5, N'May', N'مايو', N'FY2015/16', N'FQ4'),
    (20160601, '2016-06-01', 2016, N'Q2', 6, N'Jun', N'يونيو', N'FY2015/16', N'FQ4'),
    (20160701, '2016-07-01', 2016, N'Q3', 7, N'Jul', N'يوليو', N'FY2016/17', N'FQ1'),
    (20160801, '2016-08-01', 2016, N'Q3', 8, N'Aug', N'أغسطس', N'FY2016/17', N'FQ1'),
    (20160901, '2016-09-01', 2016, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2016/17', N'FQ1'),
    (20161001, '2016-10-01', 2016, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2016/17', N'FQ2'),
    (20161101, '2016-11-01', 2016, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2016/17', N'FQ2'),
    (20161201, '2016-12-01', 2016, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2016/17', N'FQ2'),
    (20170101, '2017-01-01', 2017, N'Q1', 1, N'Jan', N'يناير', N'FY2016/17', N'FQ3'),
    (20170201, '2017-02-01', 2017, N'Q1', 2, N'Feb', N'فبراير', N'FY2016/17', N'FQ3'),
    (20170301, '2017-03-01', 2017, N'Q1', 3, N'Mar', N'مارس', N'FY2016/17', N'FQ3'),
    (20170401, '2017-04-01', 2017, N'Q2', 4, N'Apr', N'أبريل', N'FY2016/17', N'FQ4'),
    (20170501, '2017-05-01', 2017, N'Q2', 5, N'May', N'مايو', N'FY2016/17', N'FQ4'),
    (20170601, '2017-06-01', 2017, N'Q2', 6, N'Jun', N'يونيو', N'FY2016/17', N'FQ4'),
    (20170701, '2017-07-01', 2017, N'Q3', 7, N'Jul', N'يوليو', N'FY2017/18', N'FQ1'),
    (20170801, '2017-08-01', 2017, N'Q3', 8, N'Aug', N'أغسطس', N'FY2017/18', N'FQ1'),
    (20170901, '2017-09-01', 2017, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2017/18', N'FQ1'),
    (20171001, '2017-10-01', 2017, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2017/18', N'FQ2'),
    (20171101, '2017-11-01', 2017, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2017/18', N'FQ2'),
    (20171201, '2017-12-01', 2017, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2017/18', N'FQ2'),
    (20180101, '2018-01-01', 2018, N'Q1', 1, N'Jan', N'يناير', N'FY2017/18', N'FQ3'),
    (20180201, '2018-02-01', 2018, N'Q1', 2, N'Feb', N'فبراير', N'FY2017/18', N'FQ3'),
    (20180301, '2018-03-01', 2018, N'Q1', 3, N'Mar', N'مارس', N'FY2017/18', N'FQ3'),
    (20180401, '2018-04-01', 2018, N'Q2', 4, N'Apr', N'أبريل', N'FY2017/18', N'FQ4'),
    (20180501, '2018-05-01', 2018, N'Q2', 5, N'May', N'مايو', N'FY2017/18', N'FQ4'),
    (20180601, '2018-06-01', 2018, N'Q2', 6, N'Jun', N'يونيو', N'FY2017/18', N'FQ4'),
    (20180701, '2018-07-01', 2018, N'Q3', 7, N'Jul', N'يوليو', N'FY2018/19', N'FQ1'),
    (20180801, '2018-08-01', 2018, N'Q3', 8, N'Aug', N'أغسطس', N'FY2018/19', N'FQ1'),
    (20180901, '2018-09-01', 2018, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2018/19', N'FQ1'),
    (20181001, '2018-10-01', 2018, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2018/19', N'FQ2'),
    (20181101, '2018-11-01', 2018, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2018/19', N'FQ2'),
    (20181201, '2018-12-01', 2018, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2018/19', N'FQ2'),
    (20190101, '2019-01-01', 2019, N'Q1', 1, N'Jan', N'يناير', N'FY2018/19', N'FQ3'),
    (20190201, '2019-02-01', 2019, N'Q1', 2, N'Feb', N'فبراير', N'FY2018/19', N'FQ3'),
    (20190301, '2019-03-01', 2019, N'Q1', 3, N'Mar', N'مارس', N'FY2018/19', N'FQ3'),
    (20190401, '2019-04-01', 2019, N'Q2', 4, N'Apr', N'أبريل', N'FY2018/19', N'FQ4'),
    (20190501, '2019-05-01', 2019, N'Q2', 5, N'May', N'مايو', N'FY2018/19', N'FQ4'),
    (20190601, '2019-06-01', 2019, N'Q2', 6, N'Jun', N'يونيو', N'FY2018/19', N'FQ4'),
    (20190701, '2019-07-01', 2019, N'Q3', 7, N'Jul', N'يوليو', N'FY2019/20', N'FQ1'),
    (20190801, '2019-08-01', 2019, N'Q3', 8, N'Aug', N'أغسطس', N'FY2019/20', N'FQ1'),
    (20190901, '2019-09-01', 2019, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2019/20', N'FQ1'),
    (20191001, '2019-10-01', 2019, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2019/20', N'FQ2'),
    (20191101, '2019-11-01', 2019, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2019/20', N'FQ2'),
    (20191201, '2019-12-01', 2019, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2019/20', N'FQ2'),
    (20200101, '2020-01-01', 2020, N'Q1', 1, N'Jan', N'يناير', N'FY2019/20', N'FQ3'),
    (20200201, '2020-02-01', 2020, N'Q1', 2, N'Feb', N'فبراير', N'FY2019/20', N'FQ3'),
    (20200301, '2020-03-01', 2020, N'Q1', 3, N'Mar', N'مارس', N'FY2019/20', N'FQ3'),
    (20200401, '2020-04-01', 2020, N'Q2', 4, N'Apr', N'أبريل', N'FY2019/20', N'FQ4'),
    (20200501, '2020-05-01', 2020, N'Q2', 5, N'May', N'مايو', N'FY2019/20', N'FQ4'),
    (20200601, '2020-06-01', 2020, N'Q2', 6, N'Jun', N'يونيو', N'FY2019/20', N'FQ4'),
    (20200701, '2020-07-01', 2020, N'Q3', 7, N'Jul', N'يوليو', N'FY2020/21', N'FQ1'),
    (20200801, '2020-08-01', 2020, N'Q3', 8, N'Aug', N'أغسطس', N'FY2020/21', N'FQ1'),
    (20200901, '2020-09-01', 2020, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2020/21', N'FQ1'),
    (20201001, '2020-10-01', 2020, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2020/21', N'FQ2'),
    (20201101, '2020-11-01', 2020, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2020/21', N'FQ2'),
    (20201201, '2020-12-01', 2020, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2020/21', N'FQ2'),
    (20210101, '2021-01-01', 2021, N'Q1', 1, N'Jan', N'يناير', N'FY2020/21', N'FQ3'),
    (20210201, '2021-02-01', 2021, N'Q1', 2, N'Feb', N'فبراير', N'FY2020/21', N'FQ3'),
    (20210301, '2021-03-01', 2021, N'Q1', 3, N'Mar', N'مارس', N'FY2020/21', N'FQ3'),
    (20210401, '2021-04-01', 2021, N'Q2', 4, N'Apr', N'أبريل', N'FY2020/21', N'FQ4'),
    (20210501, '2021-05-01', 2021, N'Q2', 5, N'May', N'مايو', N'FY2020/21', N'FQ4'),
    (20210601, '2021-06-01', 2021, N'Q2', 6, N'Jun', N'يونيو', N'FY2020/21', N'FQ4'),
    (20210701, '2021-07-01', 2021, N'Q3', 7, N'Jul', N'يوليو', N'FY2021/22', N'FQ1'),
    (20210801, '2021-08-01', 2021, N'Q3', 8, N'Aug', N'أغسطس', N'FY2021/22', N'FQ1'),
    (20210901, '2021-09-01', 2021, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2021/22', N'FQ1'),
    (20211001, '2021-10-01', 2021, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2021/22', N'FQ2'),
    (20211101, '2021-11-01', 2021, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2021/22', N'FQ2'),
    (20211201, '2021-12-01', 2021, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2021/22', N'FQ2'),
    (20220101, '2022-01-01', 2022, N'Q1', 1, N'Jan', N'يناير', N'FY2021/22', N'FQ3'),
    (20220201, '2022-02-01', 2022, N'Q1', 2, N'Feb', N'فبراير', N'FY2021/22', N'FQ3'),
    (20220301, '2022-03-01', 2022, N'Q1', 3, N'Mar', N'مارس', N'FY2021/22', N'FQ3'),
    (20220401, '2022-04-01', 2022, N'Q2', 4, N'Apr', N'أبريل', N'FY2021/22', N'FQ4'),
    (20220501, '2022-05-01', 2022, N'Q2', 5, N'May', N'مايو', N'FY2021/22', N'FQ4'),
    (20220601, '2022-06-01', 2022, N'Q2', 6, N'Jun', N'يونيو', N'FY2021/22', N'FQ4'),
    (20220701, '2022-07-01', 2022, N'Q3', 7, N'Jul', N'يوليو', N'FY2022/23', N'FQ1'),
    (20220801, '2022-08-01', 2022, N'Q3', 8, N'Aug', N'أغسطس', N'FY2022/23', N'FQ1'),
    (20220901, '2022-09-01', 2022, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2022/23', N'FQ1'),
    (20221001, '2022-10-01', 2022, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2022/23', N'FQ2'),
    (20221101, '2022-11-01', 2022, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2022/23', N'FQ2'),
    (20221201, '2022-12-01', 2022, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2022/23', N'FQ2'),
    (20230101, '2023-01-01', 2023, N'Q1', 1, N'Jan', N'يناير', N'FY2022/23', N'FQ3'),
    (20230201, '2023-02-01', 2023, N'Q1', 2, N'Feb', N'فبراير', N'FY2022/23', N'FQ3'),
    (20230301, '2023-03-01', 2023, N'Q1', 3, N'Mar', N'مارس', N'FY2022/23', N'FQ3'),
    (20230401, '2023-04-01', 2023, N'Q2', 4, N'Apr', N'أبريل', N'FY2022/23', N'FQ4');

INSERT INTO Dim_Date (date_key, month_start, year, quarter, month_num, month_name_en, month_name_ar, fiscal_year, fiscal_quarter)
VALUES
    (20230501, '2023-05-01', 2023, N'Q2', 5, N'May', N'مايو', N'FY2022/23', N'FQ4'),
    (20230601, '2023-06-01', 2023, N'Q2', 6, N'Jun', N'يونيو', N'FY2022/23', N'FQ4'),
    (20230701, '2023-07-01', 2023, N'Q3', 7, N'Jul', N'يوليو', N'FY2023/24', N'FQ1'),
    (20230801, '2023-08-01', 2023, N'Q3', 8, N'Aug', N'أغسطس', N'FY2023/24', N'FQ1'),
    (20230901, '2023-09-01', 2023, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2023/24', N'FQ1'),
    (20231001, '2023-10-01', 2023, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2023/24', N'FQ2'),
    (20231101, '2023-11-01', 2023, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2023/24', N'FQ2'),
    (20231201, '2023-12-01', 2023, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2023/24', N'FQ2'),
    (20240101, '2024-01-01', 2024, N'Q1', 1, N'Jan', N'يناير', N'FY2023/24', N'FQ3'),
    (20240201, '2024-02-01', 2024, N'Q1', 2, N'Feb', N'فبراير', N'FY2023/24', N'FQ3'),
    (20240301, '2024-03-01', 2024, N'Q1', 3, N'Mar', N'مارس', N'FY2023/24', N'FQ3'),
    (20240401, '2024-04-01', 2024, N'Q2', 4, N'Apr', N'أبريل', N'FY2023/24', N'FQ4'),
    (20240501, '2024-05-01', 2024, N'Q2', 5, N'May', N'مايو', N'FY2023/24', N'FQ4'),
    (20240601, '2024-06-01', 2024, N'Q2', 6, N'Jun', N'يونيو', N'FY2023/24', N'FQ4'),
    (20240701, '2024-07-01', 2024, N'Q3', 7, N'Jul', N'يوليو', N'FY2024/25', N'FQ1'),
    (20240801, '2024-08-01', 2024, N'Q3', 8, N'Aug', N'أغسطس', N'FY2024/25', N'FQ1'),
    (20240901, '2024-09-01', 2024, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2024/25', N'FQ1'),
    (20241001, '2024-10-01', 2024, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2024/25', N'FQ2'),
    (20241101, '2024-11-01', 2024, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2024/25', N'FQ2'),
    (20241201, '2024-12-01', 2024, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2024/25', N'FQ2'),
    (20250101, '2025-01-01', 2025, N'Q1', 1, N'Jan', N'يناير', N'FY2024/25', N'FQ3'),
    (20250201, '2025-02-01', 2025, N'Q1', 2, N'Feb', N'فبراير', N'FY2024/25', N'FQ3'),
    (20250301, '2025-03-01', 2025, N'Q1', 3, N'Mar', N'مارس', N'FY2024/25', N'FQ3'),
    (20250401, '2025-04-01', 2025, N'Q2', 4, N'Apr', N'أبريل', N'FY2024/25', N'FQ4'),
    (20250501, '2025-05-01', 2025, N'Q2', 5, N'May', N'مايو', N'FY2024/25', N'FQ4'),
    (20250601, '2025-06-01', 2025, N'Q2', 6, N'Jun', N'يونيو', N'FY2024/25', N'FQ4'),
    (20250701, '2025-07-01', 2025, N'Q3', 7, N'Jul', N'يوليو', N'FY2025/26', N'FQ1'),
    (20250801, '2025-08-01', 2025, N'Q3', 8, N'Aug', N'أغسطس', N'FY2025/26', N'FQ1'),
    (20250901, '2025-09-01', 2025, N'Q3', 9, N'Sep', N'سبتمبر', N'FY2025/26', N'FQ1'),
    (20251001, '2025-10-01', 2025, N'Q4', 10, N'Oct', N'أكتوبر', N'FY2025/26', N'FQ2'),
    (20251101, '2025-11-01', 2025, N'Q4', 11, N'Nov', N'نوفمبر', N'FY2025/26', N'FQ2'),
    (20251201, '2025-12-01', 2025, N'Q4', 12, N'Dec', N'ديسمبر', N'FY2025/26', N'FQ2'),
    (20260101, '2026-01-01', 2026, N'Q1', 1, N'Jan', N'يناير', N'FY2025/26', N'FQ3'),
    (20260201, '2026-02-01', 2026, N'Q1', 2, N'Feb', N'فبراير', N'FY2025/26', N'FQ3'),
    (20260301, '2026-03-01', 2026, N'Q1', 3, N'Mar', N'مارس', N'FY2025/26', N'FQ3'),
    (20260401, '2026-04-01', 2026, N'Q2', 4, N'Apr', N'أبريل', N'FY2025/26', N'FQ4'),
    (20260501, '2026-05-01', 2026, N'Q2', 5, N'May', N'مايو', N'FY2025/26', N'FQ4'),
    (20260601, '2026-06-01', 2026, N'Q2', 6, N'Jun', N'يونيو', N'FY2025/26', N'FQ4');

GO

INSERT INTO Dim_Period (period_key, period_type, period_label, start_date, end_date, ref_year)
VALUES
    (N'CY2015', N'Calendar year', N'2015', '2015-01-01', '2015-12-31', 2015),
    (N'CY2016', N'Calendar year', N'2016', '2016-01-01', '2016-12-31', 2016),
    (N'CY2017', N'Calendar year', N'2017', '2017-01-01', '2017-12-31', 2017),
    (N'CY2018', N'Calendar year', N'2018', '2018-01-01', '2018-12-31', 2018),
    (N'CY2019', N'Calendar year', N'2019', '2019-01-01', '2019-12-31', 2019),
    (N'CY2020', N'Calendar year', N'2020', '2020-01-01', '2020-12-31', 2020),
    (N'CY2021', N'Calendar year', N'2021', '2021-01-01', '2021-12-31', 2021),
    (N'CY2022', N'Calendar year', N'2022', '2022-01-01', '2022-12-31', 2022),
    (N'CY2023', N'Calendar year', N'2023', '2023-01-01', '2023-12-31', 2023),
    (N'CY2024', N'Calendar year', N'2024', '2024-01-01', '2024-12-31', 2024),
    (N'CY2025', N'Calendar year', N'2025', '2025-01-01', '2025-12-31', 2025),
    (N'FY2015/16', N'Fiscal year (Jul–Jun)', N'FY2015/2016', '2015-07-01', '2016-06-30', 2016),
    (N'FY2016/17', N'Fiscal year (Jul–Jun)', N'FY2016/2017', '2016-07-01', '2017-06-30', 2017),
    (N'FY2017/18', N'Fiscal year (Jul–Jun)', N'FY2017/2018', '2017-07-01', '2018-06-30', 2018),
    (N'FY2018/19', N'Fiscal year (Jul–Jun)', N'FY2018/2019', '2018-07-01', '2019-06-30', 2019),
    (N'FY2019/20', N'Fiscal year (Jul–Jun)', N'FY2019/2020', '2019-07-01', '2020-06-30', 2020),
    (N'FY2020/21', N'Fiscal year (Jul–Jun)', N'FY2020/2021', '2020-07-01', '2021-06-30', 2021),
    (N'FY2021/22', N'Fiscal year (Jul–Jun)', N'FY2021/2022', '2021-07-01', '2022-06-30', 2022),
    (N'FY2022/23', N'Fiscal year (Jul–Jun)', N'FY2022/2023', '2022-07-01', '2023-06-30', 2023),
    (N'FY2023/24', N'Fiscal year (Jul–Jun)', N'FY2023/2024', '2023-07-01', '2024-06-30', 2024),
    (N'FY2024/25', N'Fiscal year (Jul–Jun)', N'FY2024/2025', '2024-07-01', '2025-06-30', 2025);

GO

INSERT INTO Dim_Indicator (indicator_key, indicator_code, indicator_name_en, indicator_name_ar, category, unit, period_basis, definition_note)
VALUES
    (N'IND01', N'EGP_USD_EOP', N'Official exchange rate, end of period', N'سعر الدولار الرسمي (نهاية الفترة)', N'Exchange Rate', N'EGP per USD', N'Calendar year', N'Official CBE rate at year-end'),
    (N'IND02', N'EGP_USD_AVG', N'Official exchange rate, period average', N'متوسط سعر الدولار الرسمي', N'Exchange Rate', N'EGP per USD', N'Calendar year', N'Annual average official rate'),
    (N'IND03', N'CPI_INFL_AVG', N'CPI inflation, annual average', N'التضخم (متوسط سنوي)', N'Prices', N'% y/y', N'Calendar year', N'Consumer price inflation, annual average'),
    (N'IND04', N'GDP_USD_BN', N'GDP, current US$', N'الناتج المحلي (مليار دولار)', N'Growth', N'USD bn', N'Calendar year', N'Nominal GDP converted at average official rate'),
    (N'IND05', N'GDP_GROWTH', N'Real GDP growth', N'نمو الناتج المحلي الحقيقي', N'Growth', N'% y/y', N'Calendar year', N'Real GDP growth rate'),
    (N'IND06', N'FDI_NET_USD_BN', N'Net foreign direct investment inflows', N'صافي الاستثمار الأجنبي المباشر', N'External Sector', N'USD bn', N'Calendar year', N'2024 includes the Ras El-Hekma land-development deal'),
    (N'IND07', N'USD_SHARE_RESERVES', N'US dollar share of allocated global FX reserves', N'نسبة الدولار في احتياطيات العالم', N'Global Dollar', N'% of allocated reserves', N'Calendar year', N'IMF COFER, year-end (Q4)'),
    (N'IND08', N'POLICY_RATE_EOP', N'CBE overnight deposit rate, end of period', N'سعر فائدة الإيداع لليلة واحدة', N'Monetary Policy', N'%', N'Calendar year', N'CBE benchmark deposit rate at year-end'),
    (N'IND09', N'NIR_EOP_USD_BN', N'Net international reserves, end of period', N'صافي الاحتياطي الدولي', N'Reserves', N'USD bn', N'Calendar year', N'CBE net international reserves'),
    (N'IND10', N'REMIT_USD_BN', N'Remittances of Egyptians working abroad', N'تحويلات المصريين بالخارج', N'External Sector', N'USD bn', N'Fiscal year', N'Jul–Jun, CBE'),
    (N'IND11', N'TOURISM_USD_BN', N'Tourism revenues', N'إيرادات السياحة', N'External Sector', N'USD bn', N'Fiscal year', N'Jul–Jun, CBE balance of payments'),
    (N'IND12', N'SUEZ_USD_BN', N'Suez Canal revenues', N'إيرادات قناة السويس', N'External Sector', N'USD bn', N'Fiscal year', N'SCA basis to FY23/24; CBE BoP basis for FY24/25 (not strictly comparable)'),
    (N'IND13', N'EXT_DEBT_USD_BN', N'Total external debt, end of June', N'الدين الخارجي (نهاية يونيو)', N'External Sector', N'USD bn', N'Fiscal year', N'Outstanding external debt at 30 June');

GO

INSERT INTO Dim_Event (event_key, event_date, event_name_en, event_name_ar, event_type, rate_before_egp_usd, rate_after_egp_usd, data_origin, source_key)
VALUES
    (N'E01', '2016-03-14', N'Pound devalued to ~8.78 (first step)', N'تخفيض الجنيه إلى ~8.78', N'Devaluation', 7.83, 8.78, N'REAL_RECALL', N'S17'),
    (N'E02', '2016-11-03', N'First float of the pound + 300bp rate hike', N'التعويم الأول + رفع الفائدة 300 نقطة أساس', N'Float', 8.88, 13.0, N'REAL_RECALL', N'S17'),
    (N'E03', '2016-11-11', N'IMF USD 12bn three-year programme starts', N'برنامج صندوق النقد 12 مليار دولار', N'IMF programme', NULL, NULL, N'REAL', N'S13'),
    (N'E04', '2020-03-11', N'COVID-19 pandemic: tourism collapse and hot-money outflows', N'جائحة كورونا وخروج الأموال الساخنة', N'Global shock', NULL, NULL, N'REAL_RECALL', N'S17'),
    (N'E05', '2022-02-24', N'Russia–Ukraine war: foreign portfolio outflows', N'الحرب الروسية الأوكرانية', N'Global shock', NULL, NULL, N'REAL_RECALL', N'S17'),
    (N'E06', '2022-03-21', N'Devaluation (~15%) and start of tightening cycle (+100bp)', N'تخفيض جديد وبداية رفع الفائدة', N'Devaluation', 15.7, 18.3, N'REAL_RECALL', N'S17'),
    (N'E07', '2022-10-27', N'Second 2022 devaluation (~24.5) + 200bp hike', N'تخفيض أكتوبر 2022', N'Devaluation', 19.5, 24.5, N'REAL_RECALL', N'S17'),
    (N'E08', '2022-12-16', N'IMF USD 3bn programme approved', N'برنامج الصندوق 3 مليار دولار', N'IMF programme', NULL, NULL, N'REAL_RECALL', N'S17'),
    (N'E09', '2023-01-11', N'Devaluation to ~30', N'تخفيض يناير 2023', N'Devaluation', 24.8, 30.0, N'REAL_RECALL', N'S17'),
    (N'E10', '2023-12-01', N'Red Sea disruption begins to cut Suez Canal receipts', N'أزمة البحر الأحمر وتراجع إيرادات القناة', N'Regional shock', NULL, NULL, N'REAL', N'S10'),
    (N'E11', '2024-02-23', N'Ras El-Hekma investment deal announced (~USD 35bn)', N'صفقة رأس الحكمة', N'Investment', NULL, NULL, N'REAL_RECALL', N'S17'),
    (N'E12', '2024-03-06', N'Largest float: 30.9 → 49.56, deposit rate +600bp to 27.25%, bigger IMF package', N'التعويم الأكبر ورفع الفائدة 600 نقطة', N'Float', 30.9, 49.56, N'REAL', N'S04'),
    (N'E13', '2025-04-17', N'First rate cut of the easing cycle (-225bp to 25.00%)', N'بداية خفض الفائدة', N'Monetary policy', NULL, NULL, N'REAL', N'S14'),
    (N'E14', '2026-04-02', N'CBE pauses easing, deposit rate held at 19.00%', N'تثبيت الفائدة عند 19%', N'Monetary policy', NULL, NULL, N'REAL', N'S03');

GO

INSERT INTO Fact_Indicators (fact_id, period_key, indicator_key, value, data_origin, source_key, note)
VALUES
    (4, N'CY2018', N'IND01', 17.86, N'REAL', N'S03', NULL),
    (7, N'CY2021', N'IND01', 15.71, N'REAL', N'S03', NULL),
    (8, N'CY2022', N'IND01', 24.76, N'REAL', N'S03', NULL),
    (9, N'CY2023', N'IND01', 30.93, N'REAL', N'S03', NULL),
    (10, N'CY2024', N'IND01', 50.84, N'REAL', N'S03', NULL),
    (11, N'CY2025', N'IND01', 47.71, N'REAL', N'S03', NULL),
    (12, N'CY2015', N'IND02', 7.69, N'REAL', N'S02', NULL),
    (13, N'CY2016', N'IND02', 10.03, N'REAL', N'S02', NULL),
    (14, N'CY2017', N'IND02', 17.78, N'REAL', N'S02', NULL),
    (15, N'CY2018', N'IND02', 17.77, N'REAL', N'S02', NULL),
    (16, N'CY2019', N'IND02', 16.77, N'REAL', N'S02', NULL),
    (17, N'CY2020', N'IND02', 15.76, N'REAL', N'S02', NULL),
    (18, N'CY2021', N'IND02', 15.64, N'REAL', N'S02', NULL),
    (19, N'CY2022', N'IND02', 19.16, N'REAL', N'S02', NULL),
    (20, N'CY2023', N'IND02', 30.63, N'REAL', N'S02', NULL),
    (23, N'CY2015', N'IND03', 10.37, N'REAL', N'S05', NULL),
    (24, N'CY2016', N'IND03', 13.81, N'REAL', N'S05', NULL),
    (25, N'CY2017', N'IND03', 29.51, N'REAL', N'S05', NULL),
    (26, N'CY2018', N'IND03', 14.4, N'REAL', N'S05', NULL),
    (27, N'CY2019', N'IND03', 9.15, N'REAL', N'S05', NULL),
    (28, N'CY2020', N'IND03', 5.04, N'REAL', N'S05', NULL),
    (29, N'CY2021', N'IND03', 5.21, N'REAL', N'S05', NULL),
    (30, N'CY2022', N'IND03', 13.9, N'REAL', N'S05', NULL),
    (31, N'CY2023', N'IND03', 33.88, N'REAL', N'S05', NULL),
    (32, N'CY2024', N'IND03', 28.27, N'REAL', N'S05', NULL),
    (33, N'CY2025', N'IND03', 14.07, N'REAL', N'S05', NULL),
    (34, N'CY2015', N'IND04', 329.37, N'REAL', N'S06', NULL),
    (35, N'CY2016', N'IND04', 332.44, N'REAL', N'S06', NULL),
    (37, N'CY2018', N'IND04', 262.59, N'REAL', N'S06', NULL),
    (38, N'CY2019', N'IND04', 318.68, N'REAL', N'S06', NULL),
    (39, N'CY2020', N'IND04', 383.82, N'REAL', N'S06', NULL),
    (40, N'CY2021', N'IND04', 424.67, N'REAL', N'S06', NULL),
    (41, N'CY2022', N'IND04', 476.75, N'REAL', N'S06', NULL),
    (42, N'CY2023', N'IND04', 395.93, N'REAL', N'S06', NULL),
    (43, N'CY2024', N'IND04', 389.06, N'REAL', N'S06', NULL),
    (44, N'CY2025', N'IND04', 365.25, N'REAL', N'S06', NULL),
    (45, N'CY2015', N'IND05', 4.37, N'REAL', N'S07', NULL),
    (46, N'CY2016', N'IND05', 4.34, N'REAL', N'S07', NULL),
    (47, N'CY2017', N'IND05', 4.19, N'REAL', N'S07', NULL),
    (48, N'CY2018', N'IND05', 5.33, N'REAL', N'S07', NULL),
    (49, N'CY2019', N'IND05', 5.55, N'REAL', N'S07', NULL),
    (50, N'CY2020', N'IND05', 3.58, N'REAL', N'S07', NULL),
    (51, N'CY2021', N'IND05', 3.25, N'REAL', N'S07', NULL),
    (52, N'CY2022', N'IND05', 6.65, N'REAL', N'S07', NULL),
    (53, N'CY2023', N'IND05', 3.76, N'REAL', N'S07', NULL),
    (54, N'CY2024', N'IND05', 2.4, N'REAL', N'S07', NULL),
    (55, N'CY2025', N'IND05', 4.39, N'REAL', N'S07', NULL),
    (61, N'CY2020', N'IND06', 5.85, N'REAL', N'S16', NULL),
    (62, N'CY2021', N'IND06', 5.12, N'REAL', N'S16', NULL),
    (63, N'CY2022', N'IND06', 11.4, N'REAL', N'S16', NULL),
    (64, N'CY2023', N'IND06', 9.84, N'REAL', N'S16', NULL),
    (75, N'CY2023', N'IND07', 58.0, N'REAL', N'S15', NULL),
    (76, N'CY2024', N'IND07', 57.8, N'REAL', N'S15', NULL),
    (77, N'CY2025', N'IND07', 56.8, N'REAL', N'S15', NULL),
    (82, N'CY2019', N'IND08', 12.25, N'REAL', N'S03', NULL),
    (83, N'CY2020', N'IND08', 8.25, N'REAL', N'S03', NULL),
    (84, N'CY2021', N'IND08', 8.25, N'REAL', N'S03', NULL),
    (85, N'CY2022', N'IND08', 16.25, N'REAL', N'S03', NULL),
    (87, N'CY2024', N'IND08', 27.25, N'REAL', N'S03', NULL),
    (88, N'CY2025', N'IND08', 20.0, N'REAL', N'S03', NULL),
    (91, N'CY2017', N'IND09', 37.02, N'REAL', N'S13', NULL),
    (92, N'CY2018', N'IND09', 42.55, N'REAL', N'S13', NULL),
    (93, N'CY2019', N'IND09', 45.42, N'REAL', N'S13', NULL),
    (94, N'CY2020', N'IND09', 40.06, N'REAL', N'S13', NULL),
    (95, N'CY2021', N'IND09', 40.93, N'REAL', N'S13', NULL),
    (98, N'CY2024', N'IND09', 47.1, N'REAL', N'S01', NULL),
    (100, N'FY2015/16', N'IND10', 17.1, N'REAL', N'S08', NULL),
    (101, N'FY2016/17', N'IND10', 21.8, N'REAL', N'S08', NULL),
    (102, N'FY2017/18', N'IND10', 26.4, N'REAL', N'S08', NULL),
    (103, N'FY2018/19', N'IND10', 25.2, N'REAL', N'S08', NULL),
    (104, N'FY2019/20', N'IND10', 27.8, N'REAL', N'S08', NULL),
    (105, N'FY2020/21', N'IND10', 31.4, N'REAL', N'S08', NULL),
    (106, N'FY2021/22', N'IND10', 31.9, N'REAL', N'S08', NULL),
    (107, N'FY2022/23', N'IND10', 22.1, N'REAL', N'S08', NULL),
    (108, N'FY2023/24', N'IND10', 21.9, N'REAL', N'S08', NULL),
    (109, N'FY2024/25', N'IND10', 36.5, N'REAL', N'S08', NULL),
    (112, N'FY2017/18', N'IND11', 9.8, N'REAL', N'S11', NULL),
    (113, N'FY2018/19', N'IND11', 12.57, N'REAL', N'S11', NULL),
    (114, N'FY2019/20', N'IND11', 9.86, N'REAL', N'S11', NULL),
    (115, N'FY2020/21', N'IND11', 4.86, N'REAL', N'S11', NULL),
    (116, N'FY2021/22', N'IND11', 10.7, N'REAL', N'S11', NULL),
    (117, N'FY2022/23', N'IND11', 13.6, N'REAL', N'S11', NULL),
    (118, N'FY2023/24', N'IND11', 14.4, N'REAL', N'S11', NULL),
    (119, N'FY2024/25', N'IND11', 16.7, N'REAL', N'S11', NULL),
    (120, N'FY2015/16', N'IND12', 5.13, N'REAL', N'S09', NULL),
    (121, N'FY2016/17', N'IND12', 5.0, N'REAL', N'S09', NULL),
    (122, N'FY2017/18', N'IND12', 5.61, N'REAL', N'S09', NULL),
    (123, N'FY2018/19', N'IND12', 5.75, N'REAL', N'S09', NULL),
    (124, N'FY2019/20', N'IND12', 5.72, N'REAL', N'S09', NULL),
    (125, N'FY2020/21', N'IND12', 5.84, N'REAL', N'S09', NULL),
    (126, N'FY2021/22', N'IND12', 7.0, N'REAL', N'S09', NULL),
    (127, N'FY2022/23', N'IND12', 9.4, N'REAL', N'S09', NULL),
    (128, N'FY2023/24', N'IND12', 7.2, N'REAL', N'S09', NULL),
    (132, N'FY2017/18', N'IND13', 92.64, N'REAL', N'S12', NULL),
    (133, N'FY2018/19', N'IND13', 108.7, N'REAL', N'S12', NULL),
    (134, N'FY2019/20', N'IND13', 123.5, N'REAL', N'S12', NULL),
    (135, N'FY2020/21', N'IND13', 137.86, N'REAL', N'S12', NULL),
    (136, N'FY2021/22', N'IND13', 155.71, N'REAL', N'S12', NULL),
    (137, N'FY2022/23', N'IND13', 164.73, N'REAL', N'S12', NULL),
    (138, N'FY2023/24', N'IND13', 152.89, N'REAL', N'S12', NULL);

INSERT INTO Fact_Indicators (fact_id, period_key, indicator_key, value, data_origin, source_key, note)
VALUES
    (139, N'FY2024/25', N'IND13', 161.23, N'REAL', N'S12', NULL),
    (1, N'CY2015', N'IND01', 7.83, N'REAL_RECALL', N'S17', NULL),
    (2, N'CY2016', N'IND01', 18.15, N'REAL_RECALL', N'S17', NULL),
    (3, N'CY2017', N'IND01', 17.7, N'REAL_RECALL', N'S17', NULL),
    (5, N'CY2019', N'IND01', 16.05, N'REAL_RECALL', N'S17', NULL),
    (6, N'CY2020', N'IND01', 15.7, N'REAL_RECALL', N'S17', NULL),
    (56, N'CY2015', N'IND06', 6.8, N'REAL_RECALL', N'S17', NULL),
    (57, N'CY2016', N'IND06', 8.1, N'REAL_RECALL', N'S17', NULL),
    (58, N'CY2017', N'IND06', 7.9, N'REAL_RECALL', N'S17', NULL),
    (59, N'CY2018', N'IND06', 8.1, N'REAL_RECALL', N'S17', NULL),
    (60, N'CY2019', N'IND06', 9.0, N'REAL_RECALL', N'S17', NULL),
    (67, N'CY2015', N'IND07', 65.7, N'REAL_RECALL', N'S15', NULL),
    (68, N'CY2016', N'IND07', 65.3, N'REAL_RECALL', N'S15', NULL),
    (69, N'CY2017', N'IND07', 62.7, N'REAL_RECALL', N'S15', NULL),
    (70, N'CY2018', N'IND07', 61.7, N'REAL_RECALL', N'S15', NULL),
    (71, N'CY2019', N'IND07', 60.7, N'REAL_RECALL', N'S15', NULL),
    (72, N'CY2020', N'IND07', 59.0, N'REAL_RECALL', N'S15', NULL),
    (73, N'CY2021', N'IND07', 58.8, N'REAL_RECALL', N'S15', NULL),
    (74, N'CY2022', N'IND07', 58.4, N'REAL_RECALL', N'S15', NULL),
    (79, N'CY2016', N'IND08', 14.75, N'REAL_RECALL', N'S17', NULL),
    (80, N'CY2017', N'IND08', 18.75, N'REAL_RECALL', N'S17', NULL),
    (81, N'CY2018', N'IND08', 16.75, N'REAL_RECALL', N'S17', NULL),
    (89, N'CY2015', N'IND09', 16.4, N'REAL_RECALL', N'S17', NULL),
    (90, N'CY2016', N'IND09', 24.3, N'REAL_RECALL', N'S17', NULL),
    (96, N'CY2022', N'IND09', 34.0, N'REAL_RECALL', N'S17', NULL),
    (97, N'CY2023', N'IND09', 35.2, N'REAL_RECALL', N'S17', NULL),
    (130, N'FY2015/16', N'IND13', 55.8, N'REAL_RECALL', N'S17', NULL),
    (131, N'FY2016/17', N'IND13', 82.9, N'REAL_RECALL', N'S17', NULL),
    (21, N'CY2024', N'IND02', 45.1341666666667, N'SIMULATED', N'S18', N'Derived from the monthly series (partly simulated)'),
    (22, N'CY2025', N'IND02', 49.5575, N'SIMULATED', N'S18', N'Derived from the monthly series (partly simulated)'),
    (36, N'CY2017', N'IND04', 248.36, N'REAL', N'S06', N'Fall reflects the Nov-2016 float (GDP converted at a much weaker rate)'),
    (65, N'CY2024', N'IND06', 46.58, N'REAL', N'S16', N'Includes the Ras El-Hekma deal; much lower excluding it'),
    (66, N'CY2025', N'IND06', 11.9, N'SIMULATED', N'S18', N'Not yet confirmed from a source; simulated estimate'),
    (78, N'CY2015', N'IND08', 9.25, N'REAL_RECALL', N'S17', N'Low confidence – verify against CBE MPC history'),
    (86, N'CY2023', N'IND08', 21.25, N'REAL_RECALL', N'S17', N'Aggregator table showed 19.25; 21.25 matches 16.25 + 2023 hikes'),
    (99, N'CY2025', N'IND09', 49.5, N'REAL', N'S12', N'Latest verified point: end-Sept 2025'),
    (110, N'FY2015/16', N'IND11', 3.4, N'SIMULATED', N'S18', N'Estimate; not verified'),
    (111, N'FY2016/17', N'IND11', 4.4, N'SIMULATED', N'S18', N'Estimate; not verified'),
    (129, N'FY2024/25', N'IND12', 3.6, N'REAL', N'S10', N'CBE BoP basis, differs from SCA basis');

GO

INSERT INTO Fact_Monthly_FX (date_key, month_start, official_rate_egp_per_usd, parallel_rate_egp_per_usd, parallel_gap_pct, official_mom_change_pct, origin_official, origin_parallel, event_key, note)
VALUES
    (20150101, '2015-01-01', 7.18, 7.18, 0.0, NULL, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150201, '2015-02-01', 7.4, 7.42, 0.00270270270270268, 0.0306406685236769, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150301, '2015-03-01', 7.62, 7.67, 0.00656167979002631, 0.0297297297297296, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150401, '2015-04-01', 7.62, 7.7, 0.0104986876640421, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150501, '2015-05-01', 7.63, 7.73, 0.0131061598951507, 0.00131233595800517, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150601, '2015-06-01', 7.63, 7.76, 0.017038007863696, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150701, '2015-07-01', 7.83, 7.99, 0.0204342273307792, 0.0262123197903015, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150801, '2015-08-01', 7.83, 8.0, 0.0217113665389528, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20150901, '2015-09-01', 7.83, 8.02, 0.0242656449553, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20151001, '2015-10-01', 7.83, 8.03, 0.0255427841634737, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20151101, '2015-11-01', 7.83, 8.05, 0.028097062579821398, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20160101, '2016-01-01', 7.83, 8.2, 0.0472541507024264, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20160501, '2016-05-01', 8.88, 10.42, 0.173423423423423, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20160601, '2016-06-01', 8.88, 10.83, 0.219594594594595, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20160701, '2016-07-01', 8.88, 11.51, 0.296171171171171, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20160801, '2016-08-01', 8.88, 12.2, 0.373873873873874, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20160901, '2016-09-01', 8.88, 12.88, 0.450450450450451, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170101, '2017-01-01', 18.7, 18.89, 0.0101604278074867, 0.0303030303030303, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170201, '2017-02-01', 18.35, 18.52, 0.00926430517711152, -0.0187165775401068, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170301, '2017-03-01', 18.0, 18.14, 0.00777777777777788, -0.0190735694822889, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170401, '2017-04-01', 17.97, 18.1, 0.00723427935447973, -0.00166666666666671, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170501, '2017-05-01', 17.93, 18.04, 0.00613496932515334, -0.00222593210907063, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170601, '2017-06-01', 17.9, 17.99, 0.00502793296089377, -0.00167317345231466, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170701, '2017-07-01', 17.87, 17.96, 0.00503637381085609, -0.00167597765363114, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170801, '2017-08-01', 17.83, 17.91, 0.00448681996634903, -0.00223838836038071, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20170901, '2017-09-01', 17.8, 17.88, 0.00449438202247188, -0.00168255748738066, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20171001, '2017-10-01', 17.77, 17.85, 0.00450196961170524, -0.00168539325842698, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20171101, '2017-11-01', 17.73, 17.8, 0.00394811054709532, -0.00225098480585251, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180101, '2018-01-01', 17.65, 17.72, 0.00396600566572247, -0.00282485875706218, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180201, '2018-02-01', 17.7, 17.76, 0.00338983050847475, 0.00283286118980164, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180301, '2018-03-01', 17.75, 17.81, 0.00338028169014071, 0.00282485875706229, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180401, '2018-04-01', 17.8, 17.86, 0.00337078651685396, 0.0028169014084507, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180501, '2018-05-01', 17.85, 17.91, 0.00336134453781511, 0.00280898876404501, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180601, '2018-06-01', 17.9, 17.95, 0.0027932960893855, 0.00280112044817904, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180701, '2018-07-01', 17.89, 17.94, 0.00279485746226937, -0.000558659217877011, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180801, '2018-08-01', 17.89, 17.94, 0.00279485746226937, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20180901, '2018-09-01', 17.88, 17.93, 0.00279642058165552, -0.000558971492453986, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20181001, '2018-10-01', 17.87, 17.92, 0.0027979854504756, -0.000559284116330994, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20181101, '2018-11-01', 17.87, 17.92, 0.0027979854504756, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190101, '2019-01-01', 17.85, 17.89, 0.00224089635854341, -0.000559910414333564, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190201, '2019-02-01', 17.64, 17.68, 0.00226757369614505, -0.011764705882353, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190301, '2019-03-01', 17.44, 17.48, 0.00229357798165131, -0.0113378684807256, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190401, '2019-04-01', 17.23, 17.27, 0.0023215322112593, -0.0120412844036698, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190501, '2019-05-01', 17.03, 17.07, 0.00234879624192597, -0.0116076610562971, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190701, '2019-07-01', 16.69, 16.73, 0.00239664469742351, -0.00772889417360279, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190801, '2019-08-01', 16.56, 16.6, 0.0024154589371983, -0.00778909526662686, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20190901, '2019-09-01', 16.44, 16.48, 0.00243309002433079, -0.00724637681159401, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20191001, '2019-10-01', 16.31, 16.36, 0.00306560392397315, -0.00790754257907556, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20191101, '2019-11-01', 16.18, 16.23, 0.00309023485784921, -0.00797057020232983, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200101, '2020-01-01', 16.0, 16.05, 0.00312500000000004, -0.00311526479750779, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200201, '2020-02-01', 15.93, 15.99, 0.00376647834274957, -0.00437500000000002, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200401, '2020-04-01', 15.8, 15.86, 0.0037974683544304, -0.00441083805923115, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200501, '2020-05-01', 15.77, 15.83, 0.0038046924540267, -0.00189873417721531, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200601, '2020-06-01', 15.75, 15.81, 0.00380952380952393, -0.00126823081800886, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200701, '2020-07-01', 15.72, 15.78, 0.00381679389312972, -0.00190476190476185, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200801, '2020-08-01', 15.7, 15.75, 0.00318471337579629, -0.00127226463104335, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20200901, '2020-09-01', 15.67, 15.72, 0.00319081046585845, -0.00191082802547771, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20201001, '2020-10-01', 15.64, 15.69, 0.00319693094629159, -0.00191448627951496, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20201101, '2020-11-01', 15.62, 15.67, 0.00320102432778491, -0.0012787723785167, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210101, '2021-01-01', 15.61, 15.65, 0.00256245996156324, 0.00128287363694679, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210201, '2021-02-01', 15.63, 15.67, 0.00255918106205999, 0.00128122998078162, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210301, '2021-03-01', 15.65, 15.69, 0.00255591054313098, 0.00127959053103011, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210401, '2021-04-01', 15.68, 15.72, 0.00255102040816335, 0.00191693290734829, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210501, '2021-05-01', 15.72, 15.75, 0.00190839694656475, 0.00255102040816335, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210701, '2021-07-01', 15.74, 15.77, 0.00190597204574328, -0.000634920634920655, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210801, '2021-08-01', 15.74, 15.76, 0.00127064803049559, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20210901, '2021-09-01', 15.73, 15.75, 0.00127145581691024, -0.000635324015247796, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20211001, '2021-10-01', 15.72, 15.74, 0.00127226463104324, -0.000635727908455119, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20211101, '2021-11-01', 15.72, 15.73, 0.000636132315521509, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220101, '2022-01-01', 15.71, 15.71, 0.0, 0.0, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220401, '2022-04-01', 18.3, 18.61, 0.0169398907103824, 0.0639534883720931, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220501, '2022-05-01', 18.5, 18.93, 0.0232432432432432, 0.0109289617486339, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220601, '2022-06-01', 18.7, 19.26, 0.0299465240641712, 0.0108108108108107, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220701, '2022-07-01', 18.9, 19.66, 0.0402116402116404, 0.0106951871657754, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220801, '2022-08-01', 19.1, 20.06, 0.0502617801047118, 0.0105820105820107, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20220901, '2022-09-01', 19.3, 20.46, 0.0601036269430051, 0.0104712041884816, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20221101, '2022-11-01', 24.5, 29.4, 0.2, 0.113636363636364, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230201, '2023-02-01', 30.1, 35.22, 0.170099667774086, 0.0945454545454545, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230301, '2023-03-01', 30.8, 36.34, 0.17987012987013, 0.0232558139534884, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230401, '2023-04-01', 30.81, 37.07, 0.203180785459266, 0.000324675324675283, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230501, '2023-05-01', 30.83, 37.82, 0.226727213752838, 0.000649139889646211, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230601, '2023-06-01', 30.84, 38.55, 0.25, 0.000324359390204476, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230701, '2023-07-01', 30.86, 40.12, 0.300064808813999, 0.000648508430609596, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230801, '2023-08-01', 30.87, 41.67, 0.349854227405248, 0.000324044069993645, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20230901, '2023-09-01', 30.89, 45.56, 0.47491097442538, 0.000647878198898555, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20231001, '2023-10-01', 30.9, 49.44, 0.6, 0.000323729362253111, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20231101, '2023-11-01', 30.92, 55.35, 0.790103492884864, 0.000647249190938615, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20240101, '2024-01-01', 30.91, 63.37, 1.05014558395341, -0.000646621403168401, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20240401, '2024-04-01', 47.6, 48.31, 0.0149159663865546, 0.133333333333333, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20240501, '2024-05-01', 47.81, 48.29, 0.0100397406400334, 0.00441176470588234, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20240701, '2024-07-01', 48.2, 48.4, 0.00414937759336098, 0.00353945450759952, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20240801, '2024-08-01', 48.36, 48.52, 0.00330851943755173, 0.00331950207468879, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20240901, '2024-09-01', 48.52, 48.64, 0.00247320692497932, 0.00330851943755173, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20241101, '2024-11-01', 49.76, 49.8, 0.000803858520900258, 0.021975765044157, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20250101, '2025-01-01', 50.4, 50.41, 0.000198412698412698, -0.00845957111941764, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20250201, '2025-02-01', 50.73, 50.76, 0.000591366055588516, 0.00654761904761902, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20250301, '2025-03-01', 51.07, 51.11, 0.000783238691991262, 0.00670214863000207, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20250501, '2025-05-01', 50.5, 50.56, 0.00118811881188119, -0.0175097276264591, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20250701, '2025-07-01', 49.29, 49.38, 0.00182592818015825, -0.00625000000000009, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20250801, '2025-08-01', 48.97, 49.07, 0.00204206657137029, -0.00649218908500715, N'SIMULATED', N'SIMULATED', NULL, NULL);

INSERT INTO Fact_Monthly_FX (date_key, month_start, official_rate_egp_per_usd, parallel_rate_egp_per_usd, parallel_gap_pct, official_mom_change_pct, origin_official, origin_parallel, event_key, note)
VALUES
    (20250901, '2025-09-01', 48.66, 48.77, 0.00226058364159498, -0.00633040637124771, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20251001, '2025-10-01', 48.34, 48.46, 0.00248241621845247, -0.00657624332100271, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20251101, '2025-11-01', 48.02, 48.15, 0.00270720533111191, -0.00661977658254032, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20260101, '2026-01-01', 48.31, 48.47, 0.00331194369695709, 0.0125759798784322, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20260201, '2026-02-01', 48.9, 49.08, 0.003680981595092, 0.0122127923825295, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20260301, '2026-03-01', 49.5, 49.7, 0.00404040404040407, 0.0122699386503067, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20260501, '2026-05-01', 50.33, 50.56, 0.00456983906218955, 0.00821314102564097, N'SIMULATED', N'SIMULATED', NULL, NULL),
    (20151201, '2015-12-01', 7.83, 8.06, 0.029374201787995, 0.0, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20160201, '2016-02-01', 7.83, 8.33, 0.0638569604086845, 0.0, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20160401, '2016-04-01', 8.88, 10.0, 0.126126126126126, 0.032558139534884, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20161001, '2016-10-01', 8.88, 14.21, 0.600225225225225, 0.0, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20161201, '2016-12-01', 18.15, 18.15, 0.0, 0.21, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20171201, '2017-12-01', 17.7, 17.77, 0.00395480225988698, -0.00169204737732664, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20191201, '2019-12-01', 16.05, 16.1, 0.0031152647975079, -0.00803461063040789, N'REAL_RECALL', N'SIMULATED', NULL, NULL),
    (20181201, '2018-12-01', 17.86, 17.9, 0.0022396416573347, -0.000559597090095232, N'REAL', N'SIMULATED', NULL, N'CBE year-end buying rate 17.86 (Egypt Independent)'),
    (20190601, '2019-06-01', 16.82, 16.85, 0.00178359096313918, -0.0123311802701116, N'REAL', N'SIMULATED', NULL, N'Highest monthly average of Jun-2019–Jun-2021 window (Statista/LYNX)'),
    (20201201, '2020-12-01', 15.59, 15.63, 0.00256574727389358, -0.00192061459667092, N'REAL', N'SIMULATED', NULL, N'Lowest monthly average of window (Statista/LYNX)'),
    (20210601, '2021-06-01', 15.75, 15.78, 0.00190476190476185, 0.00190839694656475, N'REAL', N'SIMULATED', NULL, N'Monthly average 15.75 (Statista/LYNX)'),
    (20211201, '2021-12-01', 15.71, 15.72, 0.000636537237428403, -0.00063613231552162, N'REAL', N'SIMULATED', NULL, N'End-2021 15.71 (Macrobond via Focus Economics)'),
    (20240601, '2024-06-01', 48.03, 48.27, 0.00499687695190509, 0.00460154779334854, N'REAL', N'SIMULATED', NULL, N'CBE inter-bank weighted average 48.0303 (External Position)'),
    (20241001, '2024-10-01', 48.69, 48.77, 0.00164304785376879, 0.00350370981038739, N'REAL', N'SIMULATED', NULL, N'CBE average market rate 27-Oct-2024 (48.69 buy)'),
    (20241201, '2024-12-01', 50.83, 50.83, 0.0, 0.0215032154340835, N'REAL', N'SIMULATED', NULL, N'CBE inter-bank weighted average 50.8388 end-Dec-2024'),
    (20250601, '2025-06-01', 49.6, 49.67, 0.00141129032258069, -0.0178217821782178, N'REAL', N'SIMULATED', NULL, N'CBE inter-bank weighted average 49.5971 end-June 2025'),
    (20251201, '2025-12-01', 47.71, 47.85, 0.00293439530496742, -0.00645564348188255, N'REAL', N'SIMULATED', NULL, N'End-2025 47.71 (Macrobond via Focus Economics)'),
    (20260601, '2026-06-01', 50.75, 51.0, 0.00492610837438434, 0.00834492350486782, N'REAL', N'SIMULATED', NULL, N'USD rate 50.7515 for 6/2026 (TheGlobalEconomy.com)'),
    (20160301, '2016-03-01', 8.6, 9.29, 0.0802325581395349, 0.0983397190293742, N'SIMULATED', N'SIMULATED', N'E01', NULL),
    (20161101, '2016-11-01', 15.0, 15.3, 0.02, 0.689189189189189, N'SIMULATED', N'SIMULATED', N'E02', N'also events: E03'),
    (20200301, '2020-03-01', 15.87, 15.93, 0.00378071833648397, -0.00376647834274957, N'SIMULATED', N'SIMULATED', N'E04', NULL),
    (20220201, '2022-02-01', 15.7, 15.7, 0.0, -0.000636537237428514, N'SIMULATED', N'SIMULATED', N'E05', NULL),
    (20220301, '2022-03-01', 17.2, 17.37, 0.00988372093023271, 0.0955414012738853, N'SIMULATED', N'SIMULATED', N'E06', NULL),
    (20221001, '2022-10-01', 22.0, 24.64, 0.12, 0.139896373056995, N'SIMULATED', N'SIMULATED', N'E07', NULL),
    (20221201, '2022-12-01', 24.76, 31.69, 0.279886914378029, 0.0106122448979593, N'REAL', N'SIMULATED', N'E08', N'End-2022 24.76 (Macrobond via Focus Economics)'),
    (20230101, '2023-01-01', 27.5, 31.9, 0.16, 0.110662358642972, N'SIMULATED', N'SIMULATED', N'E09', NULL),
    (20231201, '2023-12-01', 30.93, 61.24, 0.979954736501778, 0.000323415265200522, N'REAL', N'SIMULATED', N'E10', N'End-2023 30.93 (Macrobond / CBE)'),
    (20240201, '2024-02-01', 30.9, 69.52, 1.24983818770227, -0.000323519896473723, N'SIMULATED', N'SIMULATED', N'E11', NULL),
    (20240301, '2024-03-01', 42.0, 52.5, 0.25, 0.359223300970874, N'SIMULATED', N'SIMULATED', N'E12', NULL),
    (20250401, '2025-04-01', 51.4, 51.45, 0.000972762645914393, 0.00646171920892891, N'SIMULATED', N'SIMULATED', N'E13', NULL),
    (20260401, '2026-04-01', 49.92, 50.14, 0.00440705128205132, 0.00848484848484854, N'SIMULATED', N'SIMULATED', N'E14', NULL);

GO

-- ===== Student 1 (Pages 1-2) =====
GO

-- KPI 1 (Page 1): How high did the dollar go compared to the start?
SELECT
    f.official_rate_egp_per_usd AS latest_rate,
    s.first_rate,
    ROUND((f.official_rate_egp_per_usd - s.first_rate) * 100.0 / s.first_rate, 1) AS total_rise_pct,
    s.max_rate,
    ROUND(s.avg_gap * 100, 1) AS avg_parallel_gap_pct
FROM Fact_Monthly_FX f
CROSS JOIN (
    SELECT
        (SELECT official_rate_egp_per_usd FROM Fact_Monthly_FX
         WHERE month_start = (SELECT MIN(month_start) FROM Fact_Monthly_FX)) AS first_rate,
        MAX(official_rate_egp_per_usd) AS max_rate,
        AVG(parallel_gap_pct) AS avg_gap
    FROM Fact_Monthly_FX
) s
WHERE f.month_start = (SELECT MAX(month_start) FROM Fact_Monthly_FX);
GO

-- KPI 2 (Page 2): How much reserves does Egypt have now compared to the peak?
WITH nir AS (
    SELECT p.ref_year AS yr, fi.value AS v
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code = 'NIR_EOP_USD_BN'
)
SELECT
    (SELECT v FROM nir WHERE yr = (SELECT MAX(yr) FROM nir)) AS latest_reserves_bn,
    MAX(v) AS peak_reserves_bn,
    (SELECT MIN(yr) FROM nir WHERE v = (SELECT MAX(v) FROM nir)) AS peak_year
FROM nir;
GO

-- KPI 3 (Page 2): How much did external debt grow?
WITH debt AS (
    SELECT p.ref_year AS yr, fi.value AS v
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code = 'EXT_DEBT_USD_BN'
)
SELECT
    (SELECT v FROM debt WHERE yr = (SELECT MIN(yr) FROM debt)) AS first_debt_bn,
    (SELECT v FROM debt WHERE yr = (SELECT MAX(yr) FROM debt)) AS latest_debt_bn,
    ROUND(((SELECT v FROM debt WHERE yr = (SELECT MAX(yr) FROM debt))
         - (SELECT v FROM debt WHERE yr = (SELECT MIN(yr) FROM debt))) * 100.0
         / (SELECT v FROM debt WHERE yr = (SELECT MIN(yr) FROM debt)), 0) AS debt_growth_pct;
GO

-- Query 1 (Page 1): Which months had the biggest jumps?
SELECT TOP 5
    d.year,
    d.month_name_en AS month_name,
    f.official_rate_egp_per_usd AS rate,
    ROUND(f.official_mom_change_pct * 100, 1) AS mom_change_pct,
    e.event_name_en AS event_name
FROM Fact_Monthly_FX f
JOIN Dim_Date d ON f.date_key = d.date_key
LEFT JOIN Dim_Event e ON f.event_key = e.event_key
ORDER BY f.official_mom_change_pct DESC;
GO

-- Query 2 (Page 1): How does the average rate change year by year?
WITH yearly AS (
    SELECT d.year, ROUND(AVG(f.official_rate_egp_per_usd), 2) AS avg_rate
    FROM Fact_Monthly_FX f
    JOIN Dim_Date d ON f.date_key = d.date_key
    GROUP BY d.year
)
SELECT
    year,
    avg_rate,
    ROUND((avg_rate - LAG(avg_rate) OVER (ORDER BY year)) * 100.0
          / LAG(avg_rate) OVER (ORDER BY year), 1) AS yoy_change_pct,
    CASE
        WHEN (avg_rate - LAG(avg_rate) OVER (ORDER BY year)) * 100.0
             / LAG(avg_rate) OVER (ORDER BY year) >= 25 THEN 'Sharp rise'
        WHEN (avg_rate - LAG(avg_rate) OVER (ORDER BY year)) * 100.0
             / LAG(avg_rate) OVER (ORDER BY year) >= 5  THEN 'Moderate rise'
        WHEN LAG(avg_rate) OVER (ORDER BY year) IS NULL THEN 'First year'
        ELSE 'Stable / fell'
    END AS year_type
FROM yearly
ORDER BY year;
GO

-- Query 3 (Page 2): What happened to reserves each year?
SELECT
    p.ref_year AS year,
    fi.value AS reserves_usd_bn,
    ROUND(fi.value - LAG(fi.value) OVER (ORDER BY p.ref_year), 2) AS change_usd_bn,
    CASE
        WHEN fi.value - LAG(fi.value) OVER (ORDER BY p.ref_year) > 0 THEN 'Up'
        WHEN fi.value - LAG(fi.value) OVER (ORDER BY p.ref_year) < 0 THEN 'Down'
        ELSE '-'
    END AS direction
FROM Fact_Indicators fi
JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
JOIN Dim_Period p ON fi.period_key = p.period_key
WHERE i.indicator_code = 'NIR_EOP_USD_BN'
ORDER BY p.ref_year;
GO

-- Query 4 (Page 2): Where do the dollars come from?
SELECT
    p.period_label AS fiscal_year,
    SUM(CASE WHEN i.indicator_code = 'REMIT_USD_BN'   THEN fi.value END) AS remittances,
    SUM(CASE WHEN i.indicator_code = 'TOURISM_USD_BN' THEN fi.value END) AS tourism,
    SUM(CASE WHEN i.indicator_code = 'SUEZ_USD_BN'    THEN fi.value END) AS suez,
    SUM(fi.value) AS total_inflows,
    ROUND(SUM(CASE WHEN i.indicator_code = 'REMIT_USD_BN' THEN fi.value END)
          * 100.0 / SUM(fi.value), 1) AS remittances_share_pct
FROM Fact_Indicators fi
JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
JOIN Dim_Period p ON fi.period_key = p.period_key
WHERE i.indicator_code IN ('REMIT_USD_BN', 'TOURISM_USD_BN', 'SUEZ_USD_BN')
GROUP BY p.period_label, p.ref_year
ORDER BY p.ref_year;
GO

-- Query 5 (Page 2): Is debt above its average and how does FDI compare?
WITH debt_fdi AS (
    SELECT
        p.ref_year AS year,
        MAX(CASE WHEN i.indicator_code = 'EXT_DEBT_USD_BN' THEN fi.value END) AS external_debt,
        MAX(CASE WHEN i.indicator_code = 'FDI_NET_USD_BN'  THEN fi.value END) AS fdi
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code IN ('EXT_DEBT_USD_BN', 'FDI_NET_USD_BN')
    GROUP BY p.ref_year
)
SELECT
    year,
    external_debt,
    fdi,
    CASE WHEN external_debt > (SELECT AVG(external_debt) FROM debt_fdi)
         THEN 'Above average' ELSE 'Below average' END AS debt_level
FROM debt_fdi
WHERE external_debt IS NOT NULL
ORDER BY year;
GO

-- ===== Student 2 (Pages 3-4) =====
GO

-- KPI 1 (Page 3): How bad was inflation compared to growth?
WITH x AS (
    SELECT p.ref_year AS yr,
        MAX(CASE WHEN i.indicator_code = 'GDP_GROWTH'   THEN fi.value END) AS growth,
        MAX(CASE WHEN i.indicator_code = 'CPI_INFL_AVG' THEN fi.value END) AS infl
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code IN ('GDP_GROWTH', 'CPI_INFL_AVG')
    GROUP BY p.ref_year
)
SELECT
    ROUND(AVG(infl), 1) AS avg_inflation_pct,
    ROUND(AVG(growth), 1) AS avg_real_growth_pct,
    SUM(CASE WHEN infl > growth THEN 1 ELSE 0 END) AS years_inflation_above_growth,
    COUNT(*) AS total_years
FROM x;
GO

-- KPI 2 (Page 4): How big was the biggest parallel market gap?
SELECT
    ROUND(MAX(parallel_gap_pct) * 100, 1) AS biggest_gap_pct,
    (SELECT MIN(month_start) FROM Fact_Monthly_FX
     WHERE parallel_gap_pct = (SELECT MAX(parallel_gap_pct) FROM Fact_Monthly_FX)) AS gap_month,
    SUM(CASE WHEN parallel_gap_pct > 0.10 THEN 1 ELSE 0 END) AS months_gap_above_10pct
FROM Fact_Monthly_FX;
GO

-- KPI 3 (Page 4): How high did the interest rate go?
WITH pr AS (
    SELECT p.ref_year AS yr, fi.value AS v
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code = 'POLICY_RATE_EOP'
)
SELECT
    MAX(v) AS highest_policy_rate,
    (SELECT MIN(yr) FROM pr WHERE v = (SELECT MAX(v) FROM pr)) AS in_year,
    (SELECT v FROM pr WHERE yr = (SELECT MAX(yr) FROM pr)) AS latest_policy_rate
FROM pr;
GO

-- Query 1 (Page 3): Did growth beat inflation each year?
SELECT
    p.ref_year AS year,
    MAX(CASE WHEN i.indicator_code = 'GDP_GROWTH'   THEN fi.value END) AS real_gdp_growth_pct,
    MAX(CASE WHEN i.indicator_code = 'CPI_INFL_AVG' THEN fi.value END) AS inflation_pct,
    ROUND(MAX(CASE WHEN i.indicator_code = 'GDP_GROWTH'   THEN fi.value END)
        - MAX(CASE WHEN i.indicator_code = 'CPI_INFL_AVG' THEN fi.value END), 2) AS growth_minus_inflation,
    CASE
        WHEN MAX(CASE WHEN i.indicator_code = 'CPI_INFL_AVG' THEN fi.value END)
           > MAX(CASE WHEN i.indicator_code = 'GDP_GROWTH'   THEN fi.value END)
        THEN 'Inflation higher than growth'
        ELSE 'Growth higher than inflation'
    END AS verdict
FROM Fact_Indicators fi
JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
JOIN Dim_Period p ON fi.period_key = p.period_key
WHERE i.indicator_code IN ('GDP_GROWTH', 'CPI_INFL_AVG')
GROUP BY p.ref_year
ORDER BY p.ref_year;
GO

-- Query 2 (Page 3): What happens to inflation in float and devaluation years?
SELECT
    e.event_name_en AS event_name,
    e.event_type,
    d.year AS event_year,
    infl_now.value AS inflation_that_year,
    infl_prev.value AS inflation_year_before
FROM Dim_Event e
JOIN Fact_Monthly_FX f ON f.event_key = e.event_key
JOIN Dim_Date d ON f.date_key = d.date_key
JOIN Dim_Period p ON p.ref_year = d.year AND p.period_type = 'Calendar year'
JOIN Fact_Indicators infl_now ON infl_now.period_key = p.period_key
JOIN Dim_Indicator i ON infl_now.indicator_key = i.indicator_key
     AND i.indicator_code = 'CPI_INFL_AVG'
LEFT JOIN (
    SELECT p2.ref_year, fi2.value
    FROM Fact_Indicators fi2
    JOIN Dim_Indicator i2 ON fi2.indicator_key = i2.indicator_key
    JOIN Dim_Period p2 ON fi2.period_key = p2.period_key
    WHERE i2.indicator_code = 'CPI_INFL_AVG'
) infl_prev ON infl_prev.ref_year = d.year - 1
WHERE e.event_type IN ('Float', 'Devaluation')
ORDER BY e.event_date;
GO

-- Query 3 (Page 3): Is the economy really bigger, in dollars or in pounds?
SELECT
    gdp.year,
    gdp.gdp_usd_bn,
    r.avg_rate,
    ROUND((gdp.gdp_usd_bn - LAG(gdp.gdp_usd_bn) OVER (ORDER BY gdp.year)) * 100.0
          / LAG(gdp.gdp_usd_bn) OVER (ORDER BY gdp.year), 1) AS gdp_change_pct,
    ROUND(gdp.gdp_usd_bn * r.avg_rate, 0) AS gdp_egp_bn
FROM (
    SELECT p.ref_year AS year, fi.value AS gdp_usd_bn
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code = 'GDP_USD_BN'
) gdp
JOIN (
    SELECT p.ref_year AS year, fi.value AS avg_rate
    FROM Fact_Indicators fi
    JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
    JOIN Dim_Period p ON fi.period_key = p.period_key
    WHERE i.indicator_code = 'EGP_USD_AVG'
) r ON gdp.year = r.year
ORDER BY gdp.year;
GO

-- Query 4 (Page 4): In which months was the parallel gap biggest?
SELECT TOP 10
    d.year,
    d.month_name_en AS month_name,
    f.official_rate_egp_per_usd AS official_rate,
    f.parallel_rate_egp_per_usd AS parallel_rate,
    ROUND(f.parallel_gap_pct * 100, 1) AS gap_pct,
    f.origin_parallel
FROM Fact_Monthly_FX f
JOIN Dim_Date d ON f.date_key = d.date_key
ORDER BY f.parallel_gap_pct DESC;
GO

-- Query 5 (Page 4): How did the central bank use the interest rate?
SELECT
    p.ref_year AS year,
    fi.value AS policy_rate_pct,
    (fi.value - LAG(fi.value) OVER (ORDER BY p.ref_year)) * 100 AS change_bp,
    CASE
        WHEN LAG(fi.value) OVER (ORDER BY p.ref_year) IS NULL THEN 'Start'
        WHEN fi.value > LAG(fi.value) OVER (ORDER BY p.ref_year) THEN 'Hike'
        WHEN fi.value < LAG(fi.value) OVER (ORDER BY p.ref_year) THEN 'Cut'
        ELSE 'Hold'
    END AS move
FROM Fact_Indicators fi
JOIN Dim_Indicator i ON fi.indicator_key = i.indicator_key
JOIN Dim_Period p ON fi.period_key = p.period_key
WHERE i.indicator_code = 'POLICY_RATE_EOP'
ORDER BY p.ref_year;
GO

-- Query 6 (Page 4): Did the March 2024 float close the parallel gap?
WITH fx AS (
    SELECT
        parallel_gap_pct,
        CASE WHEN date_key < (SELECT date_key FROM Fact_Monthly_FX WHERE event_key = 'E12')
             THEN '1) 12 months before March 2024'
             ELSE '2) 12 months after March 2024' END AS period
    FROM Fact_Monthly_FX
    WHERE date_key >= (SELECT date_key FROM Fact_Monthly_FX WHERE event_key = 'E12') - 10000
      AND date_key <  (SELECT date_key FROM Fact_Monthly_FX WHERE event_key = 'E12') + 10000
)
SELECT
    period,
    COUNT(*) AS months,
    ROUND(AVG(parallel_gap_pct) * 100, 1) AS avg_gap_pct,
    ROUND(MAX(parallel_gap_pct) * 100, 1) AS max_gap_pct
FROM fx
GROUP BY period
ORDER BY period;
GO
