# See global.R for setup

# UI -------------------------------------------------------------------------

message("ui")

ui <- fluidPage(
  
  tags$head(tags$link(rel = "stylesheet", type = "text/css", href = "custom.css")),

  # Navbar structure
  navbarPage(title = "NPS Visitor Stats Demo",
             theme = shinytheme("lumen"),
             windowTitle = "NPS Shiny Demo",

    # DT Table with filters ------------------------------------------

    tabPanel("DT Table", fluid = TRUE,
             icon = icon("table", lib = "font-awesome"),
             titlePanel("NPS Visitor Stats — DT Table"),

             sidebarLayout(

               # Options ------------------------------------------
               sidebarPanel(

                 # Notification -----------------------------------
                 tags$head(
                   tags$style(
                     HTML(".shiny-notification {
                            position:fixed;
                            top: calc(14%);
                            left: calc(18%);
                          }"))),

                 actionButton("show_dt_readme", "README"),
                 br(),
                 br(),

                 # Refresh ---------------------------------------
                 actionButton("dt_refresh", "Refresh"),
                 br(),
                 br(),

                 # Year Range ------------------------------------
                 sliderInput("dt_yearrange",
                             "Year",
                             min   = 2016,
                             max   = 2025,
                             value = c(2019, 2023),
                             sep   = ""),

                 # Priority Entries ------------------------------
                 checkboxInput("dt_priority",
                               "Priority only",
                               value = FALSE),

                 # State filter ----------------------------------
                 checkboxInput("dt_state", "Filter by State"),
                 conditionalPanel(
                   condition = "input.dt_state == true",
                   selectizeInput("state_id",
                                  "States",
                                  choices  = state_choices$state,
                                  selected = default_state,
                                  multiple = TRUE)
                 ),

                 # Region filter ---------------------------------
                 checkboxInput("dt_region", "Filter by Region"),
                 conditionalPanel(
                   condition = "input.dt_region == true",
                   selectizeInput("region_id",
                                  "Regions",
                                  choices  = region_choices$region,
                                  selected = NULL,
                                  multiple = TRUE)
                 ),

                 # Park type filter ------------------------------
                 checkboxInput("dt_parktype", "Filter by Park Type"),
                 conditionalPanel(
                   condition = "input.dt_parktype == true",
                   selectizeInput("dt_pick_parktype",
                                  "Park Types",
                                  choices  = NULL,
                                  multiple = TRUE)
                 ),

                 # Max visits ------------------------------------
                 numericInput("dt_max_visits",
                              "Max Recreation Visits (thousands)",
                              value = 5 * 10^3,
                              min   = 0,
                              max   = 5 * 10^3,
                              step  = 500),

                 # Keyword search in park name -------------------
                 checkboxInput("dt_keywords", "Search Park Name"),
                 conditionalPanel(
                   condition = "input.dt_keywords == true",
                   textInput("dt_pick_keywords", "Keywords")
                 ),

                 # Download csv ----------------------------------
                 downloadButton("dt_npslist", "CSV"),
                 br(),
                 br(),

                 width = 3

               ), # sidebar panel

               mainPanel(

                 h3("NPS Monthly Visits — Filtered Table"),
                 div(textOutput("dt_timestamp")),
                 br(),
                 div(
                   DT::DTOutput("dt_filtered") %>%
                     withSpinner(color = "#2d6a4f")
                 )

               ) # main panel

             ) # sidebar layout

    ), # DT Table tab panel


    # Rhandsontable ------------------------------------------

    tabPanel("Rhandson CRUD", fluid = TRUE,
             icon = icon("clipboard", lib = "font-awesome"),

             # Page navigation warning ---------------------------
             tags$head(tags$script(HTML("
               window.onbeforeunload = function() {
                 return true;
               };
             "))),

             titlePanel("NPS Visitor Stats — Rhandson CRUD"),

             sidebarLayout(

               # Options ------------------------------------------
               sidebarPanel(

                 # Notification -----------------------------------
                 tags$head(
                   tags$style(
                     HTML(".shiny-notification {
                            position:fixed;
                            top: calc(14%);
                            left: calc(18%);
                          }"))),

                 actionButton("show_rhandson_readme", "README"),
                 br(),
                 br(),

                 # State -----------------------------------------
                 selectizeInput(
                   "rh_state_id",
                   "State",
                   choices  = state_choices$state,
                   selected = default_state,
                   multiple = TRUE
                 ),

                 # Park type -------------------------------------
                 selectizeInput(
                   "rh_parktype_id",
                   "Park Type",
                   choices  = park_type_choices$park_type,
                   selected = "National Park",
                   multiple = TRUE
                 ),

                 # Save button -----------------------------------
                 actionButton("save_button", "Save Data",
                              icon("paper-plane")),
                 br(),
                 br(),

                 # Reset button ----------------------------------
                 actionButton("reset_input", "Reset"),
                 br(),
                 br(),

                 width = 3

               ), # sidebar panel

               mainPanel(

                 h3("Edit Priority and Notes"),
                 div(textOutput("rh_timestamp")),
                 br(),
                 div(
                   rHandsontableOutput("rhandson_nps") %>%
                     withSpinner(color = "#2d6a4f")
                 )

               ) # main panel

             ) # sidebar layout

    ), # Rhandsontable tab panel


    # Priority visitor distribution panel ------------------------------------

    tabPanel("View Priority", fluid = TRUE,
             icon = icon("chart-area", lib = "font-awesome"),
             titlePanel("Priority Parks — Visitor Distribution"),

             sidebarLayout(

               # Options ------------------------------------------
               sidebarPanel(

                 # Notification -----------------------------------
                 tags$head(
                   tags$style(
                     HTML(".shiny-notification {
                            position:fixed;
                            top: calc(14%);
                            left: calc(18%);
                          }"))),

                 actionButton("show_dist_readme", "README"),
                 br(),
                 br(),

                 # Refresh ---------------------------------------
                 actionButton("dist_refresh", "Refresh"),
                 br(),
                 br(),

                 # State -----------------------------------------
                 selectizeInput(
                   "dist_state_id",
                   "State",
                   choices  = state_choices$state,
                   selected = default_state,
                   multiple = FALSE
                 ),

                 width = 2

               ), # sidebar panel

               mainPanel(

                 div(textOutput("dist_timestamp")),
                 br(),
                 plotOutput("dist_plot") %>%
                   withSpinner(color = "#2d6a4f"),
                 h3("Priority Park Data"),
                 div(
                   DT::DTOutput("dist_table") %>%
                     withSpinner(color = "#2d6a4f")
                 )

               ) # main panel

             ) # sidebar layout

    ) # Priority dist panel

  ) # navbar page

) # fluid page
