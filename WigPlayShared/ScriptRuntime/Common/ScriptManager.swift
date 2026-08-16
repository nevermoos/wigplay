//
//  ScriptManager.swift
//
//  Script package storage for the JS→SwiftUI runtime. WigPlay keeps scripts in
//  the shared App Group container (no iCloud, no zip import/export) so the
//  widget extension can read the same packages the main app writes.
//

import Foundation
import SwiftUI


extension String {

    func trim() -> String {
        return self.trimmingCharacters(in: .whitespaces)
    }

    func checkIfValidFileName() -> Bool {
        let checkPath = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("wigplay-filename-check-\(self)")
        do {
            let testString = "1"
            try testString.write(to: checkPath, atomically: true, encoding: .utf8)
            try? FileManager.default.removeItem(at: checkPath)
        } catch {
            return false
        }
        return true
    }

}



class ScriptManager {

    let scriptDirectory: URL
    let isBuild: Bool

    init(isBuild: Bool) {
        self.isBuild = isBuild
        if isBuild {
            if let buildDir = Self.getSandboxBuildDirectoryURL() {
                self.scriptDirectory = buildDir
            } else {
                print("app group container unavailable; falling back to local build directory")
                self.scriptDirectory = Self.localFallbackDirectoryURL("__Build")
            }
        } else {
            // WigPlay stores scripts directly in the App Group (no iCloud layer).
            if let sandboxRoot = Self.getSandboxRootDirectoryURL() {
                self.scriptDirectory = sandboxRoot
            } else {
                print("app group container unavailable; falling back to local root directory")
                self.scriptDirectory = Self.localFallbackDirectoryURL("Documents")
            }
        }
        self.makeSureRootExist()
    }

    func makeSureRootExist() {
        self.makeSureDirectoryExist(path: self.scriptDirectory)
    }
    func makeSureDirectoryExist(path: URL) {
        do {
            try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true, attributes: [
                FileAttributeKey.protectionKey : FileProtectionType.none
            ])
        } catch {
            print("create root dir failed : \(error)")
        }
    }

    static func getSandboxRootDirectoryURL() -> URL? {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.lulujiang") {
            return url.appendingPathComponent("Documents")
        }
        return nil
    }

    static func getSandboxBuildDirectoryURL() -> URL? {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.lulujiang") {
            return url.appendingPathComponent("__Build")
        }
        return nil
    }

    /// Local, per-process fallback used when the shared app-group container is
    /// unavailable (e.g. a missing entitlement). Keeps the app functional with
    /// local-only storage instead of crashing on a force-unwrap. Prefers
    /// Application Support and degrades to the temporary directory.
    static func localFallbackDirectoryURL(_ component: String) -> URL {
        let base = (try? FileManager.default.url(for: .applicationSupportDirectory,
                                                 in: .userDomainMask,
                                                 appropriateFor: nil,
                                                 create: true))
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("WigPlay").appendingPathComponent(component)
    }

    static func getSandboxFileCount() -> Int {
        if let url = ScriptManager.getSandboxRootDirectoryURL() {
            guard let items = try? FileManager.default.contentsOfDirectory(atPath: url.path) else {
                return 0
            }

            return items.filter { item in
                return item != "__Build"
            }
            .count
        }
        return 0
    }

    func getPackagePathFromPackageName(packageName: String) -> URL {
        return self.scriptDirectory.appendingPathComponent(packageName)
    }

    func saveScript(packageName: String, content: String, imageCopyPath: URL?) -> (Bool,String) {
        let packagePath = self.getPackagePathFromPackageName(packageName: packageName)
        let package = ScriptWidgetPackage(path: packagePath)
        let result = package.writeMainFile(content: content)

        if let imageCopyPath = imageCopyPath {
            // copy images to package
            let targetDir = package.imagePath
            try? FileManager.default.copyItem(at: imageCopyPath, to: targetDir)
        }

        if result.0, !self.isBuild {
            _ = buildScriptPackage(package: package)
        }

        return result
    }

    func renameScript(srcPackageName: String, destPackageName: String) -> (Bool, String) {
        if srcPackageName == destPackageName {
            return (true, "No need rename")
        }
        let srcScriptPath = self.getPackagePathFromPackageName(packageName: srcPackageName)
        let destScriptPath = self.getPackagePathFromPackageName(packageName: destPackageName)

        let file = ScriptWidgetPackage(path: srcScriptPath)
        let renameResult = file.rename(destPath: destScriptPath)
        if renameResult.0, !self.isBuild {
            _ = removeBuildScriptPackage(package: file)
            let newPackage = self.getScriptPackage(packageName: destPackageName)
            _ = buildScriptPackage(package: newPackage)
        }
        return renameResult
    }

    func getValidPackageName(recommendPackageName: String) -> String {
        var packageName = recommendPackageName
        if self.isExist(packageName: packageName) {
            for index in 1...10000 {
                let newId = "\(recommendPackageName) (\(index))"
                if !self.isExist(packageName: newId) {
                    packageName = newId
                    break
                }
            }
        }
        return packageName
    }

    func createScript(content: String, recommendPackageName: String, imageCopyPath: URL?) -> (Bool,String) {
        // get valid id (name)
        let packageName = self.getValidPackageName(recommendPackageName: recommendPackageName)
        return self.saveScript(packageName: packageName, content: content, imageCopyPath: imageCopyPath)
    }

    /// Duplicate an existing script into a new package. Returns the new package name on success.
    func duplicateScript(sourcePackageName: String) -> (Bool, String) {
        let srcPath = self.getPackagePathFromPackageName(packageName: sourcePackageName)
        guard FileManager.default.fileExists(atPath: srcPath.path) else {
            return (false, "Source not found")
        }
        let newName = self.getValidPackageName(recommendPackageName: "\(sourcePackageName) Remix")
        let destPath = self.getPackagePathFromPackageName(packageName: newName)
        do {
            try FileManager.default.copyItem(at: srcPath, to: destPath)
        } catch {
            return (false, "Failed to duplicate: \(error.localizedDescription)")
        }
        if !self.isBuild {
            let package = self.getScriptPackage(packageName: newName)
            _ = buildScriptPackage(package: package)
        }
        return (true, newName)
    }


    func isExist(packageName: String) -> Bool {
        let dirPath = self.getPackagePathFromPackageName(packageName: packageName)
        return FileManager.default.fileExists(atPath: dirPath.path)
    }

    func scriptCount() -> Int {
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: self.scriptDirectory.path) else { return 0 }
        var count = 0;
        for (_, packageName) in items.enumerated() {
            let packagePath = self.getPackagePathFromPackageName(packageName: packageName)
            if packagePath.isDirectory {
                count += 1
            }
        }
        return count
    }

    func listScripts() -> [ScriptModel] {
        return ScriptManager.listScriptsInDirectory(dirPath: self.scriptDirectory, readonly: false)
    }

    func asyncListScripts() async -> [ScriptModel] {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global().async {
                let models = self.listScripts()
                continuation.resume(returning: models)
            }
        }
    }


    static func listBundleScripts(bundle: String, relativePath: String) -> [ScriptModel] {
        guard let bundleURL = Bundle.main.url(forResource: bundle, withExtension: "bundle") else { return [] }
        let dirPath = bundleURL.appendingPathComponent(relativePath)

        return ScriptManager.listScriptsInDirectory(dirPath: dirPath, readonly: true)
    }


    static func listScriptsInDirectory(dirPath: URL, readonly: Bool) -> [ScriptModel] {
        var models = [ScriptModel]()
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: dirPath.path) else { return [] }
        for (_, packageName) in items.enumerated() {
            let packagePath = dirPath.appendingPathComponent(packageName)
            // we only care about directory, ignore file
            if !packagePath.isDirectory {
                continue
            }
            models.append(ScriptModel(package: ScriptWidgetPackage(path: packagePath, readonly: readonly)))
        }
        models.sort { (a, b) -> Bool in
            return a.name < b.name
        }
        return models
    }

    func getScriptPackage(packageName: String) -> ScriptWidgetPackage {
        let scriptDirPath = self.getPackagePathFromPackageName(packageName: packageName)
        return ScriptWidgetPackage(path: scriptDirPath)
    }

    func deleteScript(packageName: String) -> Bool {
        let scriptDirPath = self.getPackagePathFromPackageName(packageName: packageName)
        let package = ScriptWidgetPackage(path: scriptDirPath)
        let deleteResult = package.delete()

        let deleteBuildResult = removeBuildScriptPackage(package: package)

        return deleteResult && deleteBuildResult.0
    }

    static func readBundleFile(bundle: String, fileName: String) ->  String? {
        guard let bundleUrl = Bundle.main.url(forResource: bundle, withExtension: "bundle") else {
            return nil
        }
        let filePath = bundleUrl.appendingPathComponent(fileName);
        guard let content = try? String(contentsOf: filePath, encoding: .utf8) else {
            return nil
        }
        return content
    }
}

// MARK: - Build cache (App Group)
extension ScriptManager {

    func buildScriptPackage(package: ScriptWidgetPackage) -> (Bool, String) {
        if isBuild {
            return (false, "Not work when is build is true")
        }
        guard let buildDirectory = Self.getSandboxBuildDirectoryURL() else {
            return (false, "Failed to get build directory")
        }

        self.makeSureDirectoryExist(path: buildDirectory)

        // remove target
        let targetDirectory = buildDirectory.appendingPathComponent(package.name)

        if FileManager.default.fileExists(atPath: targetDirectory.path) {
            do {
                try FileManager.default.removeItem(at: targetDirectory)
            } catch {
                return (false, "Failed to remove old files : \(error)")
            }
        }

        // copy new to target
        do {
            try FileManager.default.copyItem(at: package.path, to: targetDirectory)
        } catch {
            return (false, "Failed to copy files : \(error)")
        }

        return (true, "Succeed")
    }

    func removeBuildScriptPackage(package: ScriptWidgetPackage) -> (Bool, String) {
        if isBuild {
            return (false, "Not work when is build is true")
        }
        guard let buildDirectory = Self.getSandboxBuildDirectoryURL() else {
            return (false, "Failed to get build directory")
        }

        self.makeSureDirectoryExist(path: buildDirectory)

        // remove target
        let targetDirectory = buildDirectory.appendingPathComponent(package.name)

        if !FileManager.default.fileExists(atPath: targetDirectory.path) {
            return (true, "Already removed")
        }

        do {
            try FileManager.default.removeItem(at: targetDirectory)
        } catch {
            return (false, "Failed to remove old files : \(error)")
        }

        return (true, "Succeed")
    }

    func buildAllScriptPackages() -> (Bool, String) {
        if isBuild {
            return (false, "Not work when is build is true")
        }

        let items = listScripts()
        for item in items {
            _ = buildScriptPackage(package: item.package)
        }

        return (true, "Succeed")
    }

    func removeAllBuildScriptPackages() -> (Bool, String) {

        if isBuild {
            return (false, "Not work when is build is true")
        }

        let items = listScripts()
        for item in items {
            _ = removeBuildScriptPackage(package: item.package)
        }

        return (true, "Succeed")
    }


}


let sharedScriptManager = ScriptManager(isBuild: false)
let buildScriptManager = ScriptManager(isBuild: true)



extension URL {
    var isDirectory: Bool {
       (try? resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }
}
