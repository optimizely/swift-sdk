//
// Copyright 2019, 2021, 2026, Optimizely, Inc. and contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//    http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
//

import Foundation

struct Experiment: Codable, ExperimentCore {
    /// Valid experiment type values from the datafile.
    enum ExperimentType: String, Codable {
        case ab = "ab"
        case mab = "mab"
        case cmab = "cmab"
        case targetedDelivery = "td"
        case featureRollout = "fr"
    }

    enum Status: String, Codable {
        case running = "Running"
        case launched = "Launched"
        case paused = "Paused"
        case notStarted = "Not started"
        case archived = "Archived"
    }

    var id: String
    var key: String
    var status: Status
    var layerId: String
    var variations: [Variation]
    var trafficAllocation: [TrafficAllocation]
    var audienceIds: [String]
    var audienceConditions: ConditionHolder?
    // datafile spec defines this as [String: Any]. Supposed to be [ExperimentKey: VariationKey]
    var forcedVariations: [String: String]
    var cmab: Cmab?
    var type: ExperimentType?

    enum CodingKeys: String, CodingKey {
        case id, key, status, layerId, variations, trafficAllocation, audienceIds, audienceConditions, forcedVariations, cmab, regionCmab, type
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        key = try container.decode(String.self, forKey: .key)
        status = try container.decode(Status.self, forKey: .status)
        layerId = try container.decode(String.self, forKey: .layerId)
        variations = try container.decode([Variation].self, forKey: .variations)
        trafficAllocation = try container.decode([TrafficAllocation].self, forKey: .trafficAllocation)
        audienceIds = try container.decode([String].self, forKey: .audienceIds)
        audienceConditions = try container.decodeIfPresent(ConditionHolder.self, forKey: .audienceConditions)
        forcedVariations = try container.decode([String: String].self, forKey: .forcedVariations)
        if var regionCmab = try container.decodeIfPresent(Cmab.self, forKey: .regionCmab) {
            regionCmab.useRegion = true
            cmab = regionCmab
        } else {
            cmab = try container.decodeIfPresent(Cmab.self, forKey: .cmab)
        }
        // Gracefully handle unknown experiment types by dropping to nil
        type = try? container.decodeIfPresent(ExperimentType.self, forKey: .type)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(key, forKey: .key)
        try container.encode(status, forKey: .status)
        try container.encode(layerId, forKey: .layerId)
        try container.encode(variations, forKey: .variations)
        try container.encode(trafficAllocation, forKey: .trafficAllocation)
        try container.encode(audienceIds, forKey: .audienceIds)
        try container.encodeIfPresent(audienceConditions, forKey: .audienceConditions)
        try container.encode(forcedVariations, forKey: .forcedVariations)
        if let cmab = cmab {
            try container.encode(cmab, forKey: cmab.useRegion ? .regionCmab : .cmab)
        }
        try container.encodeIfPresent(type, forKey: .type)
    }

    // MARK: - OptimizelyConfig
    
    var variationsMap: [String: OptimizelyVariation] = [:]
    // replace with serialized string representation with audience names when ProjectConfig is ready
    var audiences: String = ""
}

extension Experiment: Equatable {
    static func == (lhs: Experiment, rhs: Experiment) -> Bool {
        return lhs.id == rhs.id &&
            lhs.key == rhs.key &&
            lhs.status == rhs.status &&
            lhs.layerId == rhs.layerId &&
            lhs.variations == rhs.variations &&
            lhs.trafficAllocation == rhs.trafficAllocation &&
            lhs.audienceIds == rhs.audienceIds &&
            lhs.audienceConditions == rhs.audienceConditions &&
            lhs.forcedVariations == rhs.forcedVariations &&
            lhs.cmab == rhs.cmab &&
            lhs.type == rhs.type
    }
}

// MARK: - Utils

extension Experiment {
    
    var isActivated: Bool {
        return status == .running
    }
    
    var isCmab: Bool {
        return cmab != nil
    }

    var isFeatureRollout: Bool {
        return type == .featureRollout
    }
}
