# [ Admissions Server ]

#  Dynamic filters ----

# The user's selection in the filter SELECT HEALTH BOARD OF TREATMENT...
# determines which choices appear in the filter SELECT HOSPITAL.
# The renderUI() command makes the process of creating these two dynamic... 
# filters very easy.

output$adm_location_types <- renderUI({
  shinyWidgets::pickerInput(
    "adm_location_type",
    label = "Select health board of treatment",
    choices = act_adm_loc_types, 
    selected = "Scotland")
})

output$adm_locations <- renderUI({
  shinyWidgets::pickerInput(
    "adm_location",
    label = "Select hospital",  
    choices = sort(
      unique(
        as.character(
          activity.admissions$hospital_name
          [activity.admissions$hbtreat_name %in% input$adm_location_type]
        )
      )
    ),
    selected = input$adm_location_type
  )
})


# Subset data based on user selection ----

# There are three filters in total: SELECT HEALTH BOARD OF TREATMENT, SELECT...
# HOSPITAL, and SELECT MEASURE.
# The reactive() command below creates a subset of the admissions dataset...
# based on the user's selections in these three filters.
# This subset will then "feed" the admissions line chart.

adm_new <- reactive({
  activity.admissions %>%
    filter(hbtreat_name %in% input$adm_location_type
           & hospital_name %in% input$adm_location 
           & Trend_Type %in% input$adm_measure_type)
})


# Chart creation  ----
output$adm_plot <- renderPlotly({
  
  
  ## Chart where location has no admissions ----
  if(sum(adm_new()$Number) == 0 & 
     !is.na(sum(adm_new()$Number))) 
    
  { 
    
    # Account for the possibility that a hospital had no admissions.
    # Create a message for this.
    
    text_no_admissions_found <- list(
      x = 5, 
      y = 2, 
      font = list(color = "#0072B2", size = 20),
      text = paste0("No admissions found for these selections."),
      xref = "x", 
      yref = "y",  
      showarrow = FALSE
    )
    
    # Visualise an empty graph with the above message in the middle.
    
    plot_ly() %>% 
      layout(annotations = text_no_admissions_found, 
             yaxis = list(showline = FALSE, 
                          showticklabels = FALSE, 
                          showgrid = FALSE), 
             xaxis = list(showline = FALSE, 
                          showticklabels = FALSE, 
                          showgrid = FALSE)) %>%  
      config(displayModeBar = FALSE,
             displaylogo = F, editable = F) 
    
  }
  
  else {
    
    ## Chart where data available ----
    
    ### Tooltip creation ----
    tooltip_adm <- paste0("Financial year: ", 
                          adm_new()$fyear, "<br>",
                          "Health board of treatment: ",
                          adm_new()$hbtreat_name, "<br>",
                          "Hospital: ",
                          adm_new()$hospital_name, "<br>",
                          input$adm_measure_type, ": ",
                          adm_new()$Number)
    
    ### Chart functionality and aesthetics ----
    plot_ly(data = adm_new(), 
            
            # Select variables to display
            x = ~fyear, y = ~Number, color = ~hospital_name,
            
            # Line colour
            
            colors = c("#0080FF"), # dark blue colour for all lines
            
            text = tooltip_adm, hoverinfo = "text", 
            
            # Chart type selection
            type = 'scatter', 
            # Turn it into line chart
            mode = 'lines+markers',
            
            width = 1000, height = 650,
            line = list(width = 3),
            marker = list(size = 12),
            # Define legend and characters to display per line
            # The "name" attribute tells plotly which variable to base the...
            # legend labels on. We use a string wrapper to deal with long names, 
            # like NHS Greater Glasgow & Clyde.
            name = ~str_wrap(hospital_name, 26)) %>%
    
    layout(
      
      #### Reactive graph title ----
      title = list(
        text = paste0(
          # e.g. Number of mental health admissions in any specialty in Scotland, by financial year, 1997/1998 - 2025/2026
          "Number of ", tolower(input$adm_measure_type), 
          " in ", input$adm_location, ",",
          "<br>",
          " by financial year, ",
          first(as.vector(adm_new()$fyear)), 
          " - ", 
          last(as.vector(adm_new()$fyear))),
        # Font size
        size = 15
        ),

      # separators = ".",
      
      #### Y-axis ----
      yaxis = list(
        title = list(
          text = input$adm_measure_type,
          standoff = 20
          ),
        automargin = TRUE,
        
        exponentformat = "none",
        
        separatethousands = TRUE,
        # Set y-axis range
        range = c(0, max(adm_new()$Number, na.rm = TRUE) * 1.1), 

        # collapse = "",
        showline = TRUE, 
        ticks = "outside"
        
      ),
      
      #### X-axis ----
      xaxis = list(
        title = list(
          text = "Financial year",
          # collapse = ""
          standoff = 20
          ),
        automargin = TRUE,
        # Angle of tick label text to prevent overlap
        tickangle = -45,
        showline = TRUE,
        ticks = "outside"),
                   
                   
      
      #### Chart margins ----
      
      margin = list(l = 90, r = 60, b = 180, t = 120),
      
      ####  Font Size ----
      
      font = list(size = 13),

      #### Legend ----
      showlegend = TRUE,
      legend = list(x = 1, 
                    y = 1,
                    # Make the legend background and legend border white
                    bgcolor = 'rgba(255, 255, 255, 0)', 
                    bordercolor = 'rgba(255, 255, 255, 0)')) %>%
      
    ### Remove unecessary buttons from modebar ----
    config(displayModeBar = TRUE,
           modeBarButtonsToRemove = list('select2d', 'lasso2d', 'zoomIn2d', 
                                         'zoomOut2d', 'autoScale2d', 
                                         'toggleSpikelines', 
                                         'hoverCompareCartesian', 
                                         'hoverClosestCartesian'), 
           displaylogo = F, editable = F)
  }
})

### Table below graph ----

# We now create the table that will go under the admissions line chart.
# We give the columns clearer names.
# The name of the last column, which is the value column, changes...
# according to the user's input in the filter SELECT MEASURE.

output$adm_table <- renderDataTable({
  datatable(adm_new() %>% 
              select(-c(Trend_Type)),
            style = 'bootstrap', 
            class = 'table-bordered table-condensed', 
            rownames = FALSE, 
            options = list(pageLength = 16, autoWidth = TRUE, dom = 'tip'),
            colnames = c("Financial year", 
                         "Health board of treatment", 
                         "Hospital", 
                         input$adm_measure_type))
})
