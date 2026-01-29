#!/bin/bash

PROJECT_PATH="$HOME/Programs/Projects"

# Function to create tmux session layout
create_tmux_session() {
    local project="$1"
    
    tmux new-session -d -s "$project" -c "$PROJECT_PATH/$project"
    
    # Window 1: Editor
    tmux rename-window -t 1 'editor'
    tmux send-keys -t "editor" "code ." C-m
    
    # Window 2: Frontend
    tmux new-window -t "$project:2" -n 'frontend' -c "$PROJECT_PATH/$project/frontend"
    tmux split-window -h -t "$project:2" -c "$PROJECT_PATH/$project/frontend"
    tmux send-keys -t "$project:2.1" "npm run dev" C-m
    
    # Window 3: Backend
    tmux new-window -t "$project:3" -n 'backend' -c "$PROJECT_PATH/$project/backend"
    tmux split-window -h -t "$project:3" -c "$PROJECT_PATH/$project/backend"
    tmux send-keys -t "$project:3.1" "nodemon server.js" C-m
    
    # Window 4: Database
    tmux new-window -t "$project:4" -n 'database' -c "$PROJECT_PATH/$project"
    
    # Window 5: AWS
    tmux new-window -t "$project:5" -n 'aws' -c "$PROJECT_PATH/$project"
}

# Function to setup Next App
setup_next_app() {
    local project="$1"
    npx create-next-app@latest frontend --yes
    # Create directory structure in second pane during tmux session
}

# Function to setup backend based on template
setup_backend() {
    local template="$1"
    local project="$2"
    
    mkdir backend
    
    case $template in
        mern)
            local packages="mongoose express cors bcrypt axios dotenv jsonwebtoken body-parser"
            ;;
        pern)
            local packages="pg express cors bcrypt axios dotenv jsonwebtoken body-parser"
            ;;
        *)
            return 1
            ;;
    esac
    
    # Backend setup will be done via tmux commands
    echo "$packages"
}

# Function to create new project
create_new_project() {
    read -p "Enter the New Project Name: " new_project
    
    if [ -d "$PROJECT_PATH/$new_project" ]; then
        echo "Project already exists. Choose that project. Exiting."
        exit 1
    fi
    
    read -p "Enter the Project Template (mern, pern, next): " template
    
    if [[ ! "$template" =~ ^(mern|pern|next)$ ]]; then
        echo -e "\nNot a valid template. Exiting."
        exit 1
    fi
    
    echo "Creating $template Stack Template"
    cd "$PROJECT_PATH"
    mkdir "$new_project" && cd "$new_project"
    
    # Setup based on template
    if [ "$template" = "next" ]; then
        setup_next_app "$new_project"
        tmux new-session -d -s "$new_project" -c "$PROJECT_PATH/$new_project"
    
        # Window 1: Editor
        tmux rename-window -t 1 'editor'
        tmux send-keys -t "editor" "code ." C-m
    
        # Window 2: Frontend
        tmux new-window -t "$new_project:2" -n 'frontend' -c "$PROJECT_PATH/$new_project/frontend"
        tmux split-window -h -t "$new_project:2" -c "$PROJECT_PATH/$new_project/frontend"
        tmux send-keys -t "$new_project:2.1" "npm run dev" C-m
        tmux send-keys -t "$new_project:2.2" "mkdir src/components src/context src/store src/hooks src/lib src/types src/utils && mkdir src/components/pages src/components/shared" C-m

        # Attach Session 
        tmux attach-session -t "$new_project:1"
        return
    fi
    
    # For MERN and PERN
    setup_next_app "$new_project"
    packages=$(setup_backend "$template" "$new_project")
    
    # Create tmux session with enhanced setup
    tmux new-session -d -s "$new_project" -c "$PROJECT_PATH/$new_project"
    
    tmux rename-window -t 1 'editor'
    tmux send-keys -t "editor" "code ." C-m
    
    tmux new-window -t "$new_project:2" -n 'frontend' -c "$PROJECT_PATH/$new_project/frontend"
    tmux split-window -h -t "$new_project:2" -c "$PROJECT_PATH/$new_project/frontend"
    tmux send-keys -t "$new_project:2.1" "npm run dev" C-m
    tmux send-keys -t "$new_project:2.2" "mkdir src/components src/context src/store src/hooks src/lib src/types src/utils && mkdir src/components/pages src/components/shared" C-m
    
    tmux new-window -t "$new_project:3" -n 'backend' -c "$PROJECT_PATH/$new_project/backend"
    tmux split-window -h -t "$new_project:3" -c "$PROJECT_PATH/$new_project/backend"
    tmux send-keys -t "$new_project:3.2" "npm init -y && npm install $packages --save && mkdir controllers routes middleware limiters utils models database && touch server.js .env .gitignore" C-m
    
    tmux new-window -t "$new_project:4" -n 'database' -c "$PROJECT_PATH/$new_project"
    [ "$template" = "pern" ] && tmux send-keys -t "$new_project:4" "psql -U postgres" C-m
    
    tmux new-window -t "$new_project:5" -n 'aws' -c "$PROJECT_PATH/$new_project"
    
    tmux attach-session -t "$new_project:1"
}

# Function to launch existing project
launch_existing_project() {
    local project="$1"
    
    if [ ! -d "$PROJECT_PATH/$project" ]; then
        echo "Invalid project name. Exiting."
        exit 1
    fi
    
    echo "Changing to project directory: $project"
    
    # Check if tmux session exists
    if ! tmux has-session -t "$project" 2>/dev/null; then
        echo "Creating new tmux session"
        create_tmux_session "$project"
    fi
    
    echo "Attaching to session"
    tmux attach-session -t "$project:1"
}

# Main script
echo -e "\nWelcome! This is the Launch Pad for Your Projects"
echo -e "\nYour projects:"
ls "$PROJECT_PATH"
echo -e ""

read -p "Enter project name or 'new' for a new project: " project

if [ "$project" = "new" ]; then
    create_new_project
else
    launch_existing_project "$project"
fi