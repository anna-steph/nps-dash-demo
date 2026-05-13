# See global.R for setup

# Server ---------------------------------------------------------------------

message("Run server")

server <- function(input, output, session) {

  # DT Filtered Tab -----------------------------------------------------------

  message("DT Filtered")

  # README
  observeEvent(input$show_dt_readme, {
    showNotification(dt_readme,
                     type = "message",
                     duration = 30)
  })

  # Park type lookup, with formatted dropdown table
  observe({
    if (input$dt_parktype == TRUE) {
      updateSelectizeInput(session, "dt_pick_parktype", choices = list(
        `Natural` = c("National Park", "National Monument",
                      "National Preserve", "National Seashore",
                      "National Lakeshore", "National Recreation Area"),
        `Historical` = c("National Historic Site", "National Historical Park",
                         "National Battlefield", "National Memorial"),
        `Other`   = c("Park (Other)", "National Parkway",
                      "National River", "National Scenic Trail")
      ),
      selected = "National Park")
    }
  })

  # Filtered reactive table
  nps_data <- reactive({
    input$dt_refresh

    # year range is the limiting filter variable
    dt_year_start <- input$dt_yearrange[1]
    dt_year_end   <- input$dt_yearrange[2]

    # Message to flag unreasonable year range
    validate(
      need(
        dt_year_end >= dt_year_start,
        "Review year range: start year later than end year.")
    )

    # Pull from nps_pool defined in database_connections.R
    nps <- nps_pool %>%
      tbl("nps_demo") %>%
      collect() %>%
      mutate(visit_date = as.Date(visit_date)) %>%
      filter(year >= dt_year_start & year <= dt_year_end) %>%
      mutate(
        priority = case_when(
          priority == 1 ~ "yes",
          priority == 2 ~ "maybe",
          TRUE          ~ ""
        )
      )

    # Format keywords
    keyword_list <- paste(input$dt_pick_keywords, collapse = "|") %>%
      tolower()

    filtered <- nps %>%
      filter(
        # Max visits
        recreation_visits <= input$dt_max_visits * 1000,

        # Priority
        conditional(input$dt_priority == TRUE,
                    (priority == "yes" | priority == "maybe")),

        # State
        conditional(input$dt_state == TRUE,
                    state %in% format_input(input$state_id)),

        # Region
        conditional(input$dt_region == TRUE,
                    region %in% format_input(input$region_id)),

        # Park type
        conditional(input$dt_parktype == TRUE,
                    park_type %in% format_input(input$dt_pick_parktype)),

        # Keywords in park name
        conditional(input$dt_keywords == TRUE,
                    grepl(keyword_list,
                          tolower(park_name)))
      ) %>%
      arrange(state, desc(visit_date))

  })

  output$dt_filtered <- DT::renderDT(
    DT::datatable(nps_data(),
                  colnames = c(
                    "ID"                = "id",
                    "Park"              = "park_name",
                    "Code"              = "unit_code",
                    "Type"              = "park_type",
                    "Region"            = "region",
                    "State"             = "state",
                    "Year"              = "year",
                    "Month"             = "month",
                    "Recreation Visits" = "recreation_visits",
                    "Non-Rec Visits"    = "non_recreation_visits",
                    "Rec Hours"         = "recreation_hours",
                    "Non-Rec Hours"     = "non_recreation_hours",
                    "Conc. Lodging"     = "concessioner_lodging",
                    "Conc. Camping"     = "concessioner_camping",
                    "Tent Campers"      = "tent_campers",
                    "RV Campers"        = "rv_campers",
                    "Backcountry"       = "backcountry",
                    "Non-Rec Overnights"= "non_recreation_overnight_stays",
                    "Misc. Overnights"  = "miscellaneous_overnight_stays",
                    "Visit Date"        = "visit_date",
                    "Priority"          = "priority",
                    "Notes"             = "notes"
                  ),
                  rownames  = FALSE,
                  selection = "single",
                  extensions = c("KeyTable", "RowGroup"),
                  filter = list(positions = "top", clear = FALSE),
                  options = list(
                    keys       = TRUE,
                    rowGroup   = list(dataSrc = c(5)),   # group by state (col 6)
                    columnDefs = list(list(visible = FALSE,
                                          targets = c(0, 2, 6, 7))), # hide id, unit_code, year, month
                    dom              = "Blfrtip",
                    orientation      = "landscape",
                    searchHighlight  = TRUE,
                    search           = list(smart = TRUE),
                    scrollX          = TRUE,
                    scrollY          = "500px",
                    pageLength       = 50,
                    orderClasses     = TRUE)
    ),
    server = FALSE
  )

  output$dt_npslist <- downloadHandler(
    filename = "nps_DTtable.csv",
    content  = function(file) {
      write.csv(nps_data(), file, row.names = FALSE)
    }
  )

  dt_tstamp <- reactive({
    input$dt_refresh
    tstamp      <- file.mtime("data/nps_demo.sqlite3")
    state_tstamp <- paste0("Last updated at: ", tstamp)
    state_tstamp
  })

  output$dt_timestamp <- renderText({ dt_tstamp() })


  # Rhandsontable CRUD Tab --------------------------------------------------

  message("Rhandsontable CRUD")

  # README
  observeEvent(input$show_rhandson_readme, {
    showNotification(rhandson_readme,
                     type = "message",
                     duration = 30)
  })

  # NPS data filtered by state and park type
  rh_nps_data <- reactive({
    input$rh_state_id
    input$rh_parktype_id

    # Note: any data cut here needs to be rejoined with SQL
    # This call doesn't cut fields; full rows are appended back to main df
    nps <- nps_pool %>%
      tbl("nps_demo") %>%
      collect() %>%
      filter(
        state     %in% format_input(input$rh_state_id),
        park_type %in% format_input(input$rh_parktype_id)
      ) %>%
      mutate(
        priority = case_when(
          priority == 1 ~ "yes",
          priority == 2 ~ "maybe",
          TRUE          ~ ""
        )
      ) %>%
      arrange(state, visit_date)

  })

  # Update and reset data from multiple inputs
  nps_values <- reactiveValues(data = as.data.frame(NULL))

  # Begin
  observeEvent(
    {input$rh_state_id
      input$rh_parktype_id
      1}, {
        nps_values$data <- rh_nps_data()
      })

  # Reset back to rh_nps_data — NOTE this does not re-pull from SQL
  observeEvent(input$reset_input, {
    nps_values$data <- rh_nps_data()
  })

  message("Rhandsontable")

  output$rhandson_nps <- renderRHandsontable({
    input$rh_state_id
    input$rh_parktype_id

    priority_options <- c("yes", "maybe", "")

    table <- rhandsontable({nps_values$data},
                           search      = TRUE,
                           highlightRow = TRUE,
                           highlightCol = TRUE,
                           stretchH    = "all",
                           height      = 500,
                           width       = 1000,
                           rowHeaders  = FALSE,
                           selectCallback = TRUE) %>%

      hot_context_menu(allowRowEdit = TRUE,
                       allowColEdit = FALSE) %>%

      # Minimise columns that don't need user attention
      hot_col(col = c("id", "unit_code", "year", "month",
                      "non_recreation_visits", "recreation_hours",
                      "non_recreation_hours", "concessioner_lodging",
                      "concessioner_camping", "tent_campers", "rv_campers",
                      "backcountry", "non_recreation_overnight_stays",
                      "miscellaneous_overnight_stays"),
              colWidths = 0.1) %>%

      hot_col(col = "priority", type = "dropdown",
              source = priority_options) %>%

      hot_col(col = "notes", colWidths = 120)

    table
  })

  # Save user-edited table
  message("Save data")

  observeEvent(input$save_button, {

    # Pull table from UI — fields likely formatted as character
    temp <- as.data.frame(hot_to_r(req(input$rhandson_nps)))

    # Format for SQLite column types
    temp_sql <- temp %>%
      mutate(priority = case_when(
        priority == "yes"   ~ 1,
        priority == "maybe" ~ 2,
        priority == ""      ~ 0
      )) %>%
      mutate(visit_date = as.character(visit_date)) %>%
      mutate(across(c(id, year, month, recreation_visits,
                      non_recreation_visits, recreation_hours,
                      non_recreation_hours, concessioner_lodging,
                      concessioner_camping, tent_campers, rv_campers,
                      backcountry, non_recreation_overnight_stays,
                      miscellaneous_overnight_stays),
                    ~ as.numeric(.)))

    # Merge edits back into the full table
    update_ids <- temp_sql$id

    orig_table <- nps_pool %>%
      tbl("nps_demo") %>%
      collect() %>%
      mutate(across(c(id, year, month, recreation_visits,
                      non_recreation_visits, recreation_hours,
                      non_recreation_hours, concessioner_lodging,
                      concessioner_camping, tent_campers, rv_campers,
                      backcountry, non_recreation_overnight_stays,
                      miscellaneous_overnight_stays),
                    ~ as.numeric(.))) %>%
      filter(!(id %in% all_of(update_ids))) %>%
      bind_rows(temp_sql)

    write.csv(orig_table,
              file     = "tests/nps_demo_backup.csv",
              row.names = FALSE)

    RSQLite::dbWriteTable(nps_pool, "nps_demo", orig_table, overwrite = TRUE)

    message("Saved")

  }) # close save

  rh_tstamp <- reactive({
    input$save_button
    tstamp       <- file.mtime("data/nps_demo.sqlite3")
    state_tstamp <- paste0("Last updated at: ", tstamp)
    state_tstamp
  })

  output$rh_timestamp <- renderText({ rh_tstamp() })


  # Priority visitor distribution tab ----------------------------------------

  message("Priority visitor dist")

  # README notification
  observeEvent(input$show_dist_readme, {
    showNotification(dt_readme,     # reuse dt readme; add dist_readme if needed
                     type     = "message",
                     duration = 30)
  })

  # "Priority" recreation visits by park type: data
  priority_visits <- reactive({
    input$dist_refresh
    input$dist_state_id

    validate(
      need(
        !(is.na(input$dist_state_id)),
        "Select a state")
    )

    filtered <- nps_pool %>%
      tbl("nps_demo") %>%
      collect() %>%
      filter(
        priority == 1,
        state %in% format_input(input$dist_state_id)
      ) %>%
      arrange(recreation_visits)

    filtered
  })

  output$dist_table <- DT::renderDT(
    DT::datatable(priority_visits(),
                  colnames = c(
                    "Park"              = "park_name",
                    "Type"              = "park_type",
                    "Region"            = "region",
                    "State"             = "state",
                    "Visit Date"        = "visit_date",
                    "Recreation Visits" = "recreation_visits",
                    "Non-Rec Visits"    = "non_recreation_visits",
                    "Rec Hours"         = "recreation_hours",
                    "Non-Rec Hours"     = "non_recreation_hours",
                    "Conc. Lodging"     = "concessioner_lodging",
                    "Conc. Camping"     = "concessioner_camping",
                    "Tent Campers"      = "tent_campers",
                    "RV Campers"        = "rv_campers",
                    "Backcountry"       = "backcountry",
                    "Non-Rec Overnights"= "non_recreation_overnight_stays",
                    "Misc. Overnights"  = "miscellaneous_overnight_stays",
                    "Priority"          = "priority",
                    "Notes"             = "notes"
                  ),
                  rownames  = FALSE,
                  selection = "single",
                  extensions = c("KeyTable", "Buttons"),
                  filter = list(positions = "top", clear = FALSE),
                  options = list(
                    keys      = TRUE,
                    columnDefs = list(list(visible = FALSE,
                                          targets = c(0, 2, 6, 7))),
                    dom       = "Blfrtip",
                    orientation = "landscape",
                    buttons   = list(
                      list(extend = "colvis", text = "Hide Fields"),
                      list(extend = "collection",
                           buttons = c("csv", "excel"),
                           text    = "Spreadsheet")),
                    searchHighlight = TRUE,
                    search    = list(smart = TRUE),
                    scrollX   = TRUE,
                    scrollY   = "300px",
                    pageLength = 50,
                    orderClasses = TRUE)) %>%
      DT::formatCurrency(c("recreation_visits"), digits = 0, currency = ""),
    server = FALSE
  )

  priority_visits_dist <- reactive({
    input$dist_refresh
    input$dist_state_id

    validate(
      need(
        !(is.na(input$dist_state_id)),
        "Select a state")
    )

    dist_df <- priority_visits()

    dist <- ggplot(dist_df,
                   aes(x = recreation_visits,
                       group = park_type,
                       fill  = park_type)) +
      geom_density(adjust = 1.5, colour = "black", size = 0.15) +
      theme_bw() +
      scale_fill_brewer(palette = "Set3") +
      facet_wrap(~park_type) +
      theme(
        legend.position = "none",
        panel.spacing   = unit(0.1, "lines"),
        axis.ticks.x    = element_blank()
      ) +
      scale_x_continuous(labels = scales::comma) +
      ggtitle(paste("Priority", input$dist_state_id,
                    "Parks — Recreation Visits by Park Type",
                    sep = " ")) +
      labs(x = "Recreation Visits")

    dist
  })

  output$dist_plot <- renderPlot({ priority_visits_dist() })

  dist_tstamp <- reactive({
    input$dist_refresh
    tstamp       <- file.mtime("data/nps_demo.sqlite3")
    state_tstamp <- paste0("NPS table last updated at: ", tstamp)
    state_tstamp
  })

  output$dist_timestamp <- renderText({ dist_tstamp() })

} # close server
