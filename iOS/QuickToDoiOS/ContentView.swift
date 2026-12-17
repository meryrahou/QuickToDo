import SwiftUI

// This is the same ContentView.swift as the macOS version
// Copy the entire content from QuickToDo/ContentView.swift to here
// The networking code will work identically on iOS

struct ContentView: View {
    @StateObject private var viewModel = TaskViewModel()
    @State private var newTaskTitle = ""

    var body: some View {
        NavigationView {
            VStack {
                if viewModel.isLoggedIn {
                    taskListView
                } else {
                    loginView
                }
            }
            .navigationTitle("QuickToDo")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private var taskListView: some View {
        VStack {
            // Header with sync status and logout
            HStack {
                if viewModel.isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                }
                Spacer()
                Button("Logout") {
                    viewModel.logout()
                }
                .font(.caption)
            }
            .padding(.horizontal)
            
            HStack {
                TextField("New Task", text: $newTaskTitle)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .onSubmit {
                        if !newTaskTitle.isEmpty {
                            viewModel.addTask(title: newTaskTitle)
                            newTaskTitle = ""
                        }
                    }
                
                Button(action: {
                    if !newTaskTitle.isEmpty {
                        viewModel.addTask(title: newTaskTitle)
                        newTaskTitle = ""
                    }
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                }
            }
            .padding(.horizontal)

            List {
                // Active tasks
                if !viewModel.tasks.isEmpty {
                    Section("Active Tasks") {
                        ForEach(viewModel.tasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                        .onDelete(perform: viewModel.deleteTask)
                    }
                }
                
                // Completed tasks
                if !viewModel.completedTasks.isEmpty {
                    Section("Completed Tasks") {
                        ForEach(viewModel.completedTasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                        .onDelete { offsets in
                            viewModel.completedTasks.remove(atOffsets: offsets)
                        }
                    }
                }
            }
            .refreshable {
                // Pull to refresh
                if viewModel.isLoggedIn {
                    // Add sync method call here
                }
            }
        }
    }
    
    private var loginView: some View {
        LoginView(viewModel: viewModel)
    }
}

struct TaskRowView: View {
    let task: Task
    let viewModel: TaskViewModel
    
    var body: some View {
        HStack {
            Button(action: {
                viewModel.toggleTask(task)
            }) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(task.isCompleted ? .green : .gray)
                    .font(.title2)
            }
            .buttonStyle(PlainButtonStyle())
            
            Text(task.title)
                .strikethrough(task.isCompleted)
                .foregroundColor(task.isCompleted ? .secondary : .primary)
            
            Spacer()
        }
        .contentShape(Rectangle())
    }
}

struct LoginView: View {
    @ObservedObject var viewModel: TaskViewModel
    @State private var username = ""
    @State private var password = ""
    @State private var isRegistering = false
    
    var body: some View {
        VStack(spacing: 30) {
            VStack(spacing: 8) {
                Image(systemName: "checklist")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                
                Text("QuickToDo")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Sign in to sync across devices")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 16) {
                TextField("Username", text: $username)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                SecureField("Password", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(spacing: 12) {
                Button(action: {
                    if isRegistering {
                        viewModel.register(username: username, password: password)
                    } else {
                        viewModel.login(username: username, password: password)
                    }
                }) {
                    HStack {
                        if viewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                        } else {
                            Text(isRegistering ? "Register" : "Login")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(username.isEmpty || password.isEmpty || viewModel.isLoading)
                
                Button(action: {
                    isRegistering.toggle()
                }) {
                    Text(isRegistering ? "Already have an account? Login" : "Don't have an account? Register")
                        .font(.footnote)
                        .foregroundColor(.blue)
                }
            }
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
}