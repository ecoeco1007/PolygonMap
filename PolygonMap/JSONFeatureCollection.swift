struct JSONFeatureCollection: Decodable {
    let type: String
    let features: [JSONFeature]
}

struct JSONFeature: Decodable {
    let type: String
    let properties: [String: String]?
    let geometry: JSONGeometry
}

struct JSONGeometry: Decodable {
    let type: String
    let coordinates: GeoJSONCoordinates
    
    // Geometryのcoordinatesを型安全にデコードするためのカスタムenum
    enum GeoJSONCoordinates: Decodable {
        case polygon([[[Double]]])
        case multiPolygon([[[[Double]]]])
        
        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            
            // MultiPolygonとしてデコードを試みる
            if let multiPolygonCoordinates = try? container.decode([[[[Double]]]].self) {
                self = .multiPolygon(multiPolygonCoordinates)
                return
            }
            
            // Polygonとしてデコードを試みる
            if let polygonCoordinates = try? container.decode([[[Double]]].self) {
                self = .polygon(polygonCoordinates)
                return
            }
            
            // どちらでもない場合はエラーを投げる
            throw DecodingError.typeMismatch(
                GeoJSONCoordinates.self,
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "GeoJSON coordinates could not be decoded as either Polygon or MultiPolygon."
                )
            )
        }
    }
}
