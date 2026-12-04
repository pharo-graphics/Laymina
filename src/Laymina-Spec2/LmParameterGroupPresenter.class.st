"
I gather editors under a title, as one row of a form: the settings of a graph, the parameters of its layout, or the layout and padding of a box. I have no value of my own: I answer my editors as `nestedEditors`, so a tree table shows them as my children, and a watcher of mine hears of the changes of all of them.

## Examples

```
LmParameterGroupPresenter exampleGraph
```

## Design Rationale

- **Polymorphic with the editors.** I answer what a form asks of a row, `labelText`, `helpText`, `input` (an empty presenter), `nestedEditors` and `whenValueChangedDo:`, as `LmParameterPresenter` does, so `LmLayoutStudioPresenter` walks its rows without asking for their kind.
- **I do not know what my editors edit**: a layout, an `LmGraphSettings` or a node; I only put them together.
- `labelText` rather than `title`, which `SpPresenter` answers as the title of a window.

## Usage

1. `LmLayoutStudioPresenter` creates me (`setTitle:editors:` on an instance it instantiates) for the Graph row, the row of the edited layout and one row per box of its sample (`newGraphRow`, `newLayoutRow`, `newBoxRows`), and watches me with `whenValueChangedDo:`.
2. `title:editors:` creates a standalone group, whose layout shows the title above the editors.
3. My editors are fixed when I am created; the studio creates new groups for another sample.
"
Class {
	#name : 'LmParameterGroupPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'title',
		'helpText',
		'editors',
		'input',
		'titleLabel'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmParameterGroupPresenter class >> exampleGraph [
	"Open a group of the editors of the settings of a graph: its title, then its editors one below the other."

	<example>
	^ self instanceGraph open
]

{ #category : 'instances' }
LmParameterGroupPresenter class >> instanceGraph [
	"A group of the editors of the settings of a graph, the small sample of the tree layout."

	<sampleInstance>
	^ self title: 'Graph' editors: (LmGraphSettings editorsOn: LmTreeLayout smallTreeSample graph)
]

{ #category : 'instance creation' }
LmParameterGroupPresenter class >> title: aString editors: aCollection [

	^ self new setTitle: aString editors: aCollection
]

{ #category : 'layout' }
LmParameterGroupPresenter >> defaultLayout [

	| box |
	box := SpBoxLayout newTopToBottom spacing: 4.
	box add: titleLabel expand: false.
	editors do: [ :each | box add: each expand: false ].
	^ box
]

{ #category : 'accessing' }
LmParameterGroupPresenter >> help: aString [

	helpText := aString.
	titleLabel help: aString
]

{ #category : 'accessing' }
LmParameterGroupPresenter >> helpText [

	^ helpText
]

{ #category : 'initialization' }
LmParameterGroupPresenter >> initializePresenters [

	editors := #(  ).
	helpText := ''.
	titleLabel := self newLabel.
	input := self newNullPresenter
]

{ #category : 'accessing' }
LmParameterGroupPresenter >> input [
	"Answer what is shown next to my title: nothing, since I only gather editors."

	^ input
]

{ #category : 'accessing' }
LmParameterGroupPresenter >> labelText [
	"Answer the text naming me in a form, my title."

	^ title
]

{ #category : 'accessing' }
LmParameterGroupPresenter >> nestedEditors [
	"Answer the editors I gather."

	^ editors
]

{ #category : 'initialization' }
LmParameterGroupPresenter >> setTitle: aString editors: aCollection [

	title := aString.
	titleLabel label: aString.
	editors := aCollection
]

{ #category : 'api - events' }
LmParameterGroupPresenter >> whenValueChangedDo: aBlock [
	"Evaluate aBlock with the new value each time one of my editors changes what it edits."

	editors do: [ :each | each whenValueChangedDo: aBlock ]
]
