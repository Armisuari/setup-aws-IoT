#include <aws/crt/Api.h>
#include <aws/iot/MqttClient.h>
#include <fstream>
#include <iostream>
#include <nlohmann/json.hpp>

using namespace Aws::Crt;
using namespace Aws::Iot;
using json = nlohmann::json;

int main(int argc, char *argv[]) {
    // Load AWS CRT
    ApiHandle apiHandle;
    
    std::cout << "======================================" << std::endl;
    std::cout << "AWS IoT MQTT Subscriber" << std::endl;
    std::cout << "======================================" << std::endl;
    std::cout << std::endl;

    // Load configuration
    std::cout << "📖 Loading configuration..." << std::endl;
    std::ifstream configFile("config.json");
    if (!configFile.is_open()) {
        std::cerr << "❌ Error: Could not open config.json" << std::endl;
        std::cerr << "Please run ./setup-iot.sh first" << std::endl;
        return 1;
    }

    json config;
    configFile >> config;
    configFile.close();

    std::string endpoint = config["endpoint"];
    std::string certPath = config["certPath"];
    std::string keyPath = config["keyPath"];
    std::string rootCAPath = config["rootCAPath"];
    std::string topic = config["topic"];
    std::string thingName = config["thingName"];

    std::cout << "Endpoint: " << endpoint << std::endl;
    std::cout << "Thing Name: " << thingName << std::endl;
    std::cout << "Topic: " << topic << std::endl;
    std::cout << std::endl;

    // Create MQTT connection
    std::cout << "🔌 Setting up MQTT connection..." << std::endl;
    
    Io::EventLoopGroup eventLoopGroup(1);
    Io::DefaultHostResolver defaultHostResolver(eventLoopGroup, 1, 5);
    Io::ClientBootstrap bootstrap(eventLoopGroup, defaultHostResolver);

    MqttClientConnectionConfigBuilder builder;
    builder.WithEndpoint(endpoint);
    builder.WithCertificateAuthority(rootCAPath.c_str());
    builder.WithClientId(thingName + "-subscriber");
    
    auto clientConfig = builder.Build();
    
    if (!clientConfig) {
        std::cerr << "❌ Error: Failed to create client configuration" << std::endl;
        std::cerr << "Error: " << ErrorDebugString(clientConfig.LastError()) << std::endl;
        return 1;
    }

    MqttClient mqttClient(bootstrap);
    auto connection = mqttClient.NewConnection(clientConfig);

    if (!connection) {
        std::cerr << "❌ Error: Failed to create MQTT connection" << std::endl;
        return 1;
    }

    // Connection callbacks
    std::promise<bool> connectionCompletedPromise;
    std::promise<void> connectionClosedPromise;

    auto onConnectionCompleted = [&](Mqtt::MqttConnection &, int errorCode, 
                                     Mqtt::ReturnCode returnCode, bool) {
        if (errorCode) {
            std::cerr << "❌ Connection failed with error: " 
                      << ErrorDebugString(errorCode) << std::endl;
            connectionCompletedPromise.set_value(false);
        } else {
            std::cout << "✅ Connected to AWS IoT Core!" << std::endl;
            connectionCompletedPromise.set_value(true);
        }
    };

    auto onDisconnect = [&](Mqtt::MqttConnection &) {
        std::cout << "🔌 Disconnected from AWS IoT" << std::endl;
        connectionClosedPromise.set_value();
    };

    connection->OnConnectionCompleted = std::move(onConnectionCompleted);
    connection->OnDisconnect = std::move(onDisconnect);

    // Connect
    std::cout << "🔄 Connecting..." << std::endl;
    if (!connection->Connect(thingName.c_str(), true, 1000)) {
        std::cerr << "❌ Failed to initiate connection" << std::endl;
        return 1;
    }

    if (!connectionCompletedPromise.get_future().get()) {
        return 1;
    }

    // Subscribe to topic
    std::promise<void> subscribeFinishedPromise;
    
    auto onMessage = [](Mqtt::MqttConnection &, const String &topic, 
                       const ByteBuf &payload, bool, Mqtt::QOS, bool) {
        std::string payloadStr(reinterpret_cast<const char*>(payload.buffer), 
                              payload.len);
        
        std::cout << "📨 Message received on topic: " << topic << std::endl;
        
        try {
            json message = json::parse(payloadStr);
            std::cout << "   Content: " << message.dump(2) << std::endl;
        } catch (json::parse_error& e) {
            std::cout << "   Raw: " << payloadStr << std::endl;
        }
        
        std::cout << std::endl;
    };

    auto onSubAck = [&](Mqtt::MqttConnection &, uint16_t packetId, 
                       const String &topic, Mqtt::QOS qos, int errorCode) {
        if (errorCode) {
            std::cerr << "❌ Subscribe failed: " << ErrorDebugString(errorCode) 
                      << std::endl;
        } else {
            std::cout << "✅ Subscribed to topic: " << topic 
                      << " (QoS: " << qos << ")" << std::endl;
        }
        subscribeFinishedPromise.set_value();
    };

    std::cout << std::endl;
    std::cout << "📡 Subscribing to topic: " << topic << std::endl;
    connection->Subscribe(topic.c_str(), AWS_MQTT_QOS_AT_LEAST_ONCE, 
                         onMessage, onSubAck);
    subscribeFinishedPromise.get_future().wait();

    std::cout << std::endl;
    std::cout << "👂 Listening for messages..." << std::endl;
    std::cout << "Press Ctrl+C to stop" << std::endl;
    std::cout << std::endl;

    // Keep running
    while (true) {
        std::this_thread::sleep_for(std::chrono::seconds(1));
    }

    // Cleanup (unreachable in this example, but good practice)
    if (connection->Disconnect()) {
        connectionClosedPromise.get_future().wait();
    }

    return 0;
}
