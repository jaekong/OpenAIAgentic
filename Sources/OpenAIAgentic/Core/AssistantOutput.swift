import Foundation
import OpenAI

public struct AssistantOutput: ConversationItem {
    
    public var id: String {
        openAIOutput.id
    }
    public var role: Role {
        get { .assistant }
        set { }
    }
    
    public var openAIOutput: Components.Schemas.OutputMessage
    
    public var asOpenAIMessage: InputItem {
//        InputItem.inputMessage(.init(role: .assistant, content: .inputItemContentList(openAIOutput.content.map {
//            
//        })))
        
//        let texts = openAIOutput.content.compactMap {
//            if case .OutputTextContent(let text) = $0 {
//                return text.text
//            } else { return nil }
//        }.map { InputContent.inputText(.init(_type: .inputText, text: $0)) }
//        return InputItem.inputMessage(EasyInputMessage(role: .assistant, content: .inputItemContentList(texts)))
        InputItem.item(.outputMessage(openAIOutput))
    }
    
    init(from openAIOutput: Components.Schemas.OutputMessage) {
        self.openAIOutput = openAIOutput
    }
}

public struct ReasoningOutput: ConversationItem {
    public var id: String {
        openAIOutput.id
    }
    public var role: Role {
        get { .assistant }
        set {}
    }
    
    public var openAIOutput: Components.Schemas.ReasoningItem
    public var asOpenAIMessage: InputItem {
        InputItem.item(.reasoningItem(openAIOutput))
    }
    
    public init(from openAIOutput: Components.Schemas.ReasoningItem) {
        self.openAIOutput = openAIOutput
    }
}
