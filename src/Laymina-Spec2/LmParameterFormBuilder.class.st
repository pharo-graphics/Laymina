"
I am a parameter builder that also chooses an editor for each parameter: each describing message records the `LmParameterPresenter` subclass of its kind (`number:` an `LmNumberParameterPresenter`, ...). `editorsOn:` then answers one editor per parameter, editing an object. See `LmParameterBuilder` for how parameters are described.

## Examples

```
LmParameterFormBuilder exampleGrid
```

## Design Rationale

- **The core stays free of Spec.** Layouts only know `LmParameterBuilder`; I subclass it here, in `Laymina-Spec2`, so the dependency goes from the studio to the core only.
- **Double dispatch through the builder.** The message a layout class sends tells me the kind, so no table or kind symbol maps parameters to editors.
- **Editors are made once the description ends,** since a parameter is configured after my message answers it: `editorsOn:instantiatedBy:` reads the complete parameters.

## Usage

1. `LmLayoutStudioPresenter>>showEditors` creates me, has the class of the edited layout describe its parameters with `parametersOn:`, and asks `editorsOn:instantiatedBy:` with a block instantiating each editor in the studio; `editorsOf:` does the same for one layout with standalone editors.
2. I can also describe parameters of any object with a getter and setter (`(builder point: #extent) label: 'Extent'`), then answer their editors with `editorsOn:`.
3. I am used for one form and then dropped.
"
Class {
	#name : 'LmParameterFormBuilder',
	#superclass : 'LmParameterBuilder',
	#instVars : [
		'editorClasses'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'instance creation' }
LmParameterFormBuilder class >> editorsOf: aLayout [
	"Answer one editor per parameter of aLayout, as its class describes them in parametersOn:."

	| builder |
	builder := self new.
	aLayout class parametersOn: builder.
	^ builder editorsOn: aLayout
]

{ #category : 'examples' }
LmParameterFormBuilder class >> exampleGrid [
	"Open the editors of the parameters of a grid layout, one below the other."

	<example>
	| presenter box |
	presenter := SpPresenter new.
	box := SpBoxLayout newTopToBottom spacing: 4.
	(self editorsOf: LmGridLayout new) do: [ :each | box add: each expand: false ].
	presenter layout: box.
	^ presenter asWindow
		  title: 'Laymina grid parameters';
		  initialExtent: 500 @ 200;
		  open
]

{ #category : 'private' }
LmParameterFormBuilder >> add: aParameter editedBy: aClass [
	"Record that aParameter is edited by an instance of aClass, and answer it to configure."

	editorClasses at: aParameter put: aClass.
	^ aParameter
]

{ #category : 'describing' }
LmParameterFormBuilder >> boolean: aSelector [

	^ self add: (super boolean: aSelector) editedBy: LmBooleanParameterPresenter
]

{ #category : 'describing' }
LmParameterFormBuilder >> choice: aSelector [

	^ self add: (super choice: aSelector) editedBy: LmChoiceParameterPresenter
]

{ #category : 'accessing' }
LmParameterFormBuilder >> editorClassOf: aParameter [
	"Answer the class of the editor of aParameter, chosen by the message that described it."

	^ editorClasses at: aParameter
]

{ #category : 'editors' }
LmParameterFormBuilder >> editorsOn: anObject [
	"Answer one standalone editor per parameter described so far, each editing that parameter in anObject."

	^ self editorsOn: anObject instantiatedBy: [ :each | each new ]
]

{ #category : 'editors' }
LmParameterFormBuilder >> editorsOn: anObject instantiatedBy: aBlock [
	"Answer one editor per parameter described so far, in order, each editing that parameter in anObject. aBlock answers a new presenter of the editor class it receives, so that an owner can instantiate it."

	^ self parameters collect: [ :each |
		  (aBlock value: (self editorClassOf: each))
			  setParameter: each layout: anObject;
			  yourself ]
]

{ #category : 'initialization' }
LmParameterFormBuilder >> initialize [

	super initialize.
	editorClasses := IdentityDictionary new
]

{ #category : 'describing' }
LmParameterFormBuilder >> layout: aSelector [

	^ self add: (super layout: aSelector) editedBy: LmLayoutParameterPresenter
]

{ #category : 'describing' }
LmParameterFormBuilder >> number: aSelector [

	^ self add: (super number: aSelector) editedBy: LmNumberParameterPresenter
]

{ #category : 'describing' }
LmParameterFormBuilder >> point: aSelector [

	^ self add: (super point: aSelector) editedBy: LmPointParameterPresenter
]
