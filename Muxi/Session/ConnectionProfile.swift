import Foundation

struct ConnectionProfile: Equatable {
    var host: String
    var port: Int
    var username: String
    var password: String
    var term = "xterm-256color"
    var environment = ["LANG": "en_US.UTF-8"]
}
