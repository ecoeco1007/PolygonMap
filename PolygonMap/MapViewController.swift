import UIKit
import MapKit
import ZIPFoundation

class MapViewController: UIViewController, MKMapViewDelegate {

    let mapView = MKMapView()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // マップビューをビューに追加
        view.addSubview(mapView)
        
        // Auto Layoutの制約を設定
        mapView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        // デリゲートを設定
        mapView.delegate = self
        
        // 東京の中心座標を設定
        let tokyoCoordinate = CLLocationCoordinate2D(latitude: 35.6895, longitude: 139.6917)
        let region = MKCoordinateRegion(center: tokyoCoordinate, latitudinalMeters: 50000, longitudinalMeters: 50000)
        mapView.setRegion(region, animated: true)

//        loadGeoJSONAndDrawPolygons()
//        loadJSONWithCodable()
        loadJSONFromZip()
    }
    
    private func loadGeoJSONAndDrawPolygons() {
        // プロジェクト内のGeoJSONファイルを読み込む
        guard let geoJSONURL = Bundle.main.url(
            forResource: "tokyo_city",
            withExtension: "geojson"
        ) else {
            print("Error: tokyo.geojson not found.")
            return
        }

        do {
            let data = try Data(contentsOf: geoJSONURL)
            let decoder = JSONDecoder()
            let geoJSON = try decoder.decode(GeoJSONFeatureCollection.self, from: data)

            for feature in geoJSON.features {
                // MultiPolygonの座標をMKPolygonに変換
                let coordinates = feature.geometry.coordinates

                for polygonCoordinates in coordinates {
                    for linearRing in polygonCoordinates {
                        let innerCoordinates = linearRing.map { CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) }

                        // MKPolygonを生成
                        let polygon = MKPolygon(coordinates: innerCoordinates, count: innerCoordinates.count)

                        // マップに追加
                        mapView.addOverlay(polygon)
                    }
                }
            }
        } catch {
            print("Error loading or parsing GeoJSON: \(error)")
        }
    }
    
    private func loadJSONWithCodable() {
        guard let geoJSONURL = Bundle.main.url(
            forResource: "tokyo_city_polygon",
            withExtension: "json"
        ) else {
            print("Error: GeoJSON file not found.")
            return
        }

        do {
            let data = try Data(contentsOf: geoJSONURL)
            let decoder = JSONDecoder()
            let featureCollection = try decoder.decode(JSONFeatureCollection.self, from: data)

            for feature in featureCollection.features {
                switch feature.geometry.coordinates {
                case .polygon(let coordinates):
                    // Polygonの処理
                    let linearRing = coordinates[0]
                    let locations = linearRing.map { CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) }
                    let polygon = MKPolygon(coordinates: locations, count: locations.count)
                    mapView.addOverlay(polygon)
                    
                case .multiPolygon(let coordinates):
                    // MultiPolygonの処理
                    for polygonCoordinates in coordinates {
                        for linearRing in polygonCoordinates {
                            let locations = linearRing.map { CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) }
                            let polygon = MKPolygon(coordinates: locations, count: locations.count)
                            mapView.addOverlay(polygon)
                        }
                    }
                }
            }
        } catch {
            print("Error decoding JSON: \(error)")
        }
    }

    private func loadJSONFromZip() {
        // プロジェクト内のZIPファイルのURLを取得
        guard let zippedFileURL = Bundle.main.url(
            forResource: "tokyo_city_polygon_zip",
            withExtension: "zip"
        ) else {
            print("Error: Zipped file not found in bundle.")
            return
        }

        let fileManager = FileManager()
        let tempDirectoryURL = fileManager.temporaryDirectory
        let unzippedFileURL = tempDirectoryURL.appendingPathComponent("tokyo_city_polygon_zip.json")

        do {
            // 既存のファイルが存在するか確認し、存在する場合は削除
            if fileManager.fileExists(atPath: unzippedFileURL.path) {
                try fileManager.removeItem(at: unzippedFileURL)
            }
            // 1. ZIPファイルを解凍
            // ZIPファイルをArchiveとして開く
            guard let archive = Archive(url: zippedFileURL, accessMode: .read) else {
                throw NSError(domain: "ZipError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to open zip archive."])
            }
            
            // 目的のGeoJSONファイルを探して解凍
            if let entry = archive["tokyo_city_polygon.json"] {
                try archive.extract(entry, to: unzippedFileURL)
            } else {
                print("Error: 'tokyo_city_polygon.json' not found in zip archive.")
                return
            }
            
            // 2. 解凍されたGeoJSONファイルのデータを読み込む
            let unzippedData = try Data(contentsOf: unzippedFileURL)
            
            // 3. JSONDecoderを使用してデータをパース
            let decoder = JSONDecoder()
            let featureCollection = try decoder.decode(JSONFeatureCollection.self, from: unzippedData)

            // 4. パースしたデータからポリゴンを作成し、マップに追加
            for feature in featureCollection.features {
                switch feature.geometry.coordinates {
                case .polygon(let coordinates):
                    if let linearRing = coordinates.first {
                        let locations = linearRing.map { CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) }
                        let polygon = MKPolygon(coordinates: locations, count: locations.count)
                        mapView.addOverlay(polygon)
                    }
                case .multiPolygon(let coordinates):
                    for polygonCoordinates in coordinates {
                        if let linearRing = polygonCoordinates.first {
                            let locations = linearRing.map { CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) }
                            let polygon = MKPolygon(coordinates: locations, count: locations.count)
                            mapView.addOverlay(polygon)
                        }
                    }
                }
            }
        } catch {
            print("Error processing zip or json: \(error)")
        }
    }
    
    // MKMapViewDelegateの必須メソッド
    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let polygon = overlay as? MKPolygon {
            let renderer = MKPolygonRenderer(polygon: polygon)
            renderer.fillColor = UIColor.blue.withAlphaComponent(0.2)
            renderer.strokeColor = UIColor.blue.withAlphaComponent(0.8)
            renderer.lineWidth = 1.0
            return renderer
        }
        return MKOverlayRenderer()
    }
    
}
