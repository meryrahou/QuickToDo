//
//  ContentView.swift
//  QuickToDo
//
//  Created by mery Rahou on 27/4/2025.
//

import SwiftUI
import Foundation

struct Task: Identifiable, Codable {
    var id = UUID()
    var title: String
    var isCompleted: Bool = false
    var createdAt: Date = Date()
    var serverID: String?
    
    enum CodingKeys: String, CodingKey {
        case id, title, isCompleted, createdAt, serverID
    }
}

struct User: Codable {
    let id: String
    let username: String
    let token: String
}

struct APIResponse<T: Codable>: Codable {
    let success: Bool
    let data: T?
    let message: String?
}

class TaskViewModel: ObservableObject {
    @Published var tasks: [Task] = []
    @Published var completedTasks: [Task] = []
    @Published var isLoggedIn = false
    @Published var currentUser: User?
    @Published var isLoading = false
    
    // TODO: Replace with your deployed server URL after deployment
    private let baseURL = "https://your-railway-app.railway.app/api"
    private let tasksKey = "tasksKey"
    private let completedTasksKey = "completedTasksKey"
    private let userKey = "currentUser"
    
    init() {
        loadStoredUser()
        loadTasks()
        if isLoggedIn {
            syncWithServer()
        }
    }

    func addTask(title: String) {
        let newTask = Task(title: title)
        tasks.append(newTask)
        saveTasks()
        
        if isLoggedIn {
            uploadTaskToServer(newTask)
        }
    }

    func toggleTask(_ task: Task) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isCompleted.toggle()
            if tasks[index].isCompleted {
                completedTasks.append(tasks[index])
                tasks.remove(at: index)
            }
        } else if let index = completedTasks.firstIndex(where: { $0.id == task.id }) {
            completedTasks[index].isCompleted.toggle()
            if !completedTasks[index].isCompleted {
                tasks.append(completedTasks[index])
                completedTasks.remove(at: index)
            }
        }
        saveTasks()
        
        if isLoggedIn {
            updateTaskOnServer(task)
        }
    }

    func deleteTask(at offsets: IndexSet) {
        let tasksToDelete = offsets.map { tasks[$0] }
        tasks.remove(atOffsets: offsets)
        saveTasks()
        
        if isLoggedIn {
            for task in tasksToDelete {
                deleteTaskOnServer(task)
            }
        }
    }

    // Save tasks and completed tasks
    private func saveTasks() {
        // Ensure both tasks and completed tasks are saved properly
        if let taskData = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(taskData, forKey: tasksKey)
        }
        if let completedTaskData = try? JSONEncoder().encode(completedTasks) {
            UserDefaults.standard.set(completedTaskData, forKey: completedTasksKey)
        }
        
        // Ensure synchronization
        UserDefaults.standard.synchronize()
    }

    // Load tasks and completed tasks
    private func loadTasks() {
        if let taskData = UserDefaults.standard.data(forKey: tasksKey),
           let savedTasks = try? JSONDecoder().decode([Task].self, from: taskData) {
            tasks = savedTasks
        }
        if let completedTaskData = UserDefaults.standard.data(forKey: completedTasksKey),
           let savedCompletedTasks = try? JSONDecoder().decode([Task].self, from: completedTaskData) {
            completedTasks = savedCompletedTasks
        }
    }
    
    // MARK: - Authentication
    func login(username: String, password: String) {
        isLoading = true
        
        guard let url = URL(string: "\(baseURL)/auth/login") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let loginData = ["username": username, "password": password]
        request.httpBody = try? JSONSerialization.data(withJSONObject: loginData)
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                guard let data = data,
                      let apiResponse = try? JSONDecoder().decode(APIResponse<User>.self, from: data),
                      let user = apiResponse.data else {
                    return
                }
                
                self?.currentUser = user
                self?.isLoggedIn = true
                self?.saveUser(user)
                self?.syncWithServer()
            }
        }.resume()
    }
    
    func register(username: String, password: String) {
        isLoading = true
        
        guard let url = URL(string: "\(baseURL)/auth/register") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let registerData = ["username": username, "password": password]
        request.httpBody = try? JSONSerialization.data(withJSONObject: registerData)
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                guard let data = data,
                      let apiResponse = try? JSONDecoder().decode(APIResponse<User>.self, from: data),
                      let user = apiResponse.data else {
                    return
                }
                
                self?.currentUser = user
                self?.isLoggedIn = true
                self?.saveUser(user)
                self?.syncWithServer()
            }
        }.resume()
    }
    
    func logout() {
        currentUser = nil
        isLoggedIn = false
        UserDefaults.standard.removeObject(forKey: userKey)
    }
    
    private func loadStoredUser() {
        if let userData = UserDefaults.standard.data(forKey: userKey),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            currentUser = user
            isLoggedIn = true
        }
    }
    
    private func saveUser(_ user: User) {
        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: userKey)
        }
    }
    
    // MARK: - Server Sync
    private func syncWithServer() {
        guard let user = currentUser else { return }
        
        guard let url = URL(string: "\(baseURL)/tasks") else { return }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(user.token)", forHTTPHeaderField: "Authorization")
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let data = data,
                      let apiResponse = try? JSONDecoder().decode(APIResponse<[Task]>.self, from: data),
                      let serverTasks = apiResponse.data else {
                    return
                }
                
                self?.mergeTasks(serverTasks)
            }
        }.resume()
    }
    
    private func mergeTasks(_ serverTasks: [Task]) {
        // Simple merge strategy - server wins for conflicts
        let activeTasks = serverTasks.filter { !$0.isCompleted }
        let completedServerTasks = serverTasks.filter { $0.isCompleted }
        
        tasks = activeTasks
        completedTasks = completedServerTasks
        saveTasks()
    }
    
    private func uploadTaskToServer(_ task: Task) {
        guard let user = currentUser else { return }
        guard let url = URL(string: "\(baseURL)/tasks") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(user.token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONEncoder().encode(task)
        
        URLSession.shared.dataTask(with: request).resume()
    }
    
    private func updateTaskOnServer(_ task: Task) {
        guard let user = currentUser else { return }
        guard let serverID = task.serverID else { return }
        guard let url = URL(string: "\(baseURL)/tasks/\(serverID)") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(user.token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONEncoder().encode(task)
        
        URLSession.shared.dataTask(with: request).resume()
    }
    
    private func deleteTaskOnServer(_ task: Task) {
        guard let user = currentUser else { return }
        guard let serverID = task.serverID else { return }
        guard let url = URL(string: "\(baseURL)/tasks/\(serverID)") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(user.token)", forHTTPHeaderField: "Authorization")
        
        URLSession.shared.dataTask(with: request).resume()
    }
}


struct ContentView: View {
    @StateObject private var viewModel = TaskViewModel()
    @State private var newTaskTitle = ""

    var body: some View {
        VStack {
            if viewModel.isLoggedIn {
                taskListView
            } else {
                loginView
            }
        }
        .frame(width: 300, height: 400)
        .padding()
    }
    
    private var taskListView: some View {
        VStack {
            // Header with sync status and logout
            HStack {
                Text("QuickToDo")
                    .font(.headline)
                Spacer()
                if viewModel.isLoading {
                    ProgressView()
                        .scaleEffect(0.5)
                }
                Button("Logout") {
                    viewModel.logout()
                }
                .font(.caption)
            }
            .padding(.bottom, 5)
            
            HStack {
                TextField("New Task", text: $newTaskTitle, onCommit: {
                    if !newTaskTitle.isEmpty {
                        viewModel.addTask(title: newTaskTitle)
                        newTaskTitle = ""
                    }
                })
                .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button(action: {
                    if !newTaskTitle.isEmpty {
                        viewModel.addTask(title: newTaskTitle)
                        newTaskTitle = ""
                    }
                }) {
                    Image(systemName: "plus")
                }
            }
            .padding(.bottom)

            List {
                // Active tasks
                Section(header: Text("Active Tasks")) {
                    ForEach(viewModel.tasks) { task in
                        HStack {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .onTapGesture {
                                    viewModel.toggleTask(task)
                                }
                            Text(task.title)
                                .strikethrough(task.isCompleted)
                        }
                    }
                    .onDelete(perform: viewModel.deleteTask)
                }
                
                // Completed tasks
                Section(header: Text("Completed Tasks")) {
                    ForEach(viewModel.completedTasks) { task in
                        HStack {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .onTapGesture {
                                    viewModel.toggleTask(task)
                                }
                            Text(task.title)
                                .strikethrough(task.isCompleted)
                        }
                    }
                    .onDelete { offsets in
                        viewModel.completedTasks.remove(atOffsets: offsets)
                    }
                }
            }
        }
    }
    
    private var loginView: some View {
        LoginView(viewModel: viewModel)
    }
}

struct LoginView: View {
    @ObservedObject var viewModel: TaskViewModel
    @State private var username = ""
    @State private var password = ""
    @State private var isRegistering = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("QuickToDo Sync")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Sign in to sync across devices")
                .font(.caption)
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                TextField("Username", text: $username)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                SecureField("Password", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(spacing: 8) {
                Button(action: {
                    if isRegistering {
                        viewModel.register(username: username, password: password)
                    } else {
                        viewModel.login(username: username, password: password)
                    }
                }) {
                    if viewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Text(isRegistering ? "Register" : "Login")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
                .disabled(username.isEmpty || password.isEmpty || viewModel.isLoading)
                
                Button(action: {
                    isRegistering.toggle()
                }) {
                    Text(isRegistering ? "Already have an account? Login" : "Don't have an account? Register")
                        .font(.caption)
                }
            }
            
            Divider()
            
            Button("Use Offline Mode") {
                // This allows using the app without sync
                viewModel.isLoggedIn = false
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
    }
}
