"
I am the layout studio: I list the layouts a user can choose, show the description of the selected one and an editor for each of its parameters, and draw a sample graph laid out with it. Each change of a parameter draws the sample again, so the effect of a parameter can be seen at once. I am built entirely on the class-side `parameters`, `layoutName` and `description` of the layout classes.

## Examples

```
LmLayoutStudioPresenter exampleDefault.
LmLayoutStudioPresenter exampleGrid
```

## Design Rationale

- **Generic.** I know no layout: a layout class appears in my list when it answers a `layoutName` (`LmLayout class>>namedLayoutClasses`), and its form comes from its `parametersOn:`, described to an `LmParameterFormBuilder`. A new layout or a new parameter shows up without changing me.
- **Samples come from the Bloc adapter.** A sample is a label associated with an `LmBlocGraphBuilder` class-side `instance…` method answering a builder of a graph; I replace its layout with the edited one. A new builder is asked at each drawing, since a builder is built once.
- **The preview is a picture.** I draw the built Bloc element into a `Form` shown by an image presenter, scaled down to 1000 @ 800 when larger, so I work with any Spec backend and need no Bloc presenter.
- **A new layout per choice.** Choosing a layout class edits a new instance with the default parameters; the previous one is dropped.

## Usage

1. Users open me with `LmLayoutStudioPresenter new open`.
2. `selectLayoutClass:` and `selectSample:` do from code what the lists do; `editedLayout`, `editors` and `previewForm` answer what I show.
3. I keep the edited layout as long as I am open; nothing else refers to it.

## Implementation Notes

- Drawing builds the whole graph again (elements, measures, layout run): instant on the small samples, about a second on the larger ones.
- `formOf:` sends `forceLayout` to the detached element so that it is measured before `asForm`.
"
Class {
	#name : 'LmLayoutStudioPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'layoutList',
		'sampleList',
		'descriptionText',
		'editorsPresenter',
		'editors',
		'preview',
		'editedLayout'
	],
	#category : 'Laymina-Spec2-Studio',
	#package : 'Laymina-Spec2',
	#tag : 'Studio'
}

{ #category : 'examples' }
LmLayoutStudioPresenter class >> exampleDefault [
	"Open the studio on a tree layout: choose a layout on the left, change its parameters and watch the preview."

	<example>
	^ self instanceDefault open
]

{ #category : 'examples' }
LmLayoutStudioPresenter class >> exampleGrid [
	"Open the studio on a grid layout, whose alignments can be tried on nodes of different sizes."

	<example>
	^ self instanceGrid open
]

{ #category : 'instances' }
LmLayoutStudioPresenter class >> instanceDefault [
	"A studio editing a tree layout on ten collection classes."

	<sampleInstance>
	^ self new
]

{ #category : 'instances' }
LmLayoutStudioPresenter class >> instanceGrid [
	"A studio editing a grid layout on boxes of different heights, where alignments show."

	<sampleInstance>
	| studio |
	studio := self new.
	studio selectLayoutClass: LmGridLayout.
	studio selectSample: studio samples second.
	^ studio
]

{ #category : 'layout' }
LmLayoutStudioPresenter >> defaultLayout [

	^ SpPanedLayout newLeftToRight
		  positionOfSlider: 420;
		  add: (SpBoxLayout newTopToBottom
			   spacing: 6;
			   add: layoutList height: 220;
			   add: descriptionText height: 110;
			   add: sampleList expand: false;
			   add: editorsPresenter;
			   yourself);
		  add: preview;
		  yourself
]

{ #category : 'private' }
LmLayoutStudioPresenter >> drawPreview [
	"Lay out the selected sample with the edited layout and show it."

	preview image: (self formOf: (LmBlocGraphBuilder perform: sampleList selectedItem value))
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> editedLayout [

	^ editedLayout
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> editors [

	^ editors
]

{ #category : 'private' }
LmLayoutStudioPresenter >> formOf: aBuilder [
	"Answer a picture of the graph of aBuilder laid out with the edited layout, scaled down to fit 1000 @ 800."

	| element form |
	aBuilder layout: editedLayout.
	element := aBuilder build.
	element background: Color white.
	element forceLayout.
	form := element asForm.
	^ (form width > 1000 or: [ form height > 800 ])
		  ifTrue: [ form scaledToSize: 1000 @ 800 ]
		  ifFalse: [ form ]
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializePresenters [

	editors := #(  ).
	layoutList := self newList.
	layoutList
		items: LmLayout namedLayoutClasses asArray;
		display: [ :each | each layoutName ].
	sampleList := self newDropList.
	sampleList
		items: self samples;
		display: [ :each | each key ].
	descriptionText := self newText.
	descriptionText beNotEditable.
	editorsPresenter := self newPresenter.
	preview := self newImage.
	layoutList whenSelectedItemChangedDo: [ :each | self layoutClassChosen: each ].
	sampleList whenSelectedItemChangedDo: [ :each | self drawPreview ].
	self selectLayoutClass: LmTreeLayout
]

{ #category : 'initialization' }
LmLayoutStudioPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Laymina layout studio';
		initialExtent: 1300 @ 850
]

{ #category : 'private' }
LmLayoutStudioPresenter >> layoutClassChosen: aClass [
	"A user chose aClass: edit a new layout of that class and draw the sample with it."

	editedLayout := aClass new.
	descriptionText text: aClass description.
	self showEditors.
	self drawPreview
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> previewForm [

	^ preview image
]

{ #category : 'accessing' }
LmLayoutStudioPresenter >> samples [
	"Answer the graphs a user can lay out: labels associated with the LmBlocGraphBuilder methods answering a builder of each graph."

	^ {
		  ('Ten collection classes' -> #instanceTree).
		  ('Ten collection classes, as high as their methods' -> #instanceNonLayeredTree).
		  ('Collection classes' -> #instanceTreeLeftRightLarge).
		  ('Bloc package dependencies' -> #instanceSugiyamaLeftRightLarge) }
]

{ #category : 'api - selecting' }
LmLayoutStudioPresenter >> selectLayoutClass: aClass [
	"Edit a new layout of aClass, with its default parameters."

	layoutList selectItem: aClass
]

{ #category : 'api - selecting' }
LmLayoutStudioPresenter >> selectSample: anAssociation [

	sampleList selectItem: anAssociation
]

{ #category : 'private' }
LmLayoutStudioPresenter >> showEditors [
	"Show one editor per parameter of the edited layout, as its class describes them to an LmParameterFormBuilder; each change draws the preview again."

	| builder box |
	builder := LmParameterFormBuilder new.
	editedLayout class parametersOn: builder.
	editors := builder editorsOn: editedLayout instantiatedBy: [ :each | self instantiate: each ].
	editors do: [ :each | each whenValueChangedDo: [ :value | self drawPreview ] ].
	box := SpBoxLayout newTopToBottom spacing: 4.
	editors do: [ :each | box add: each expand: false ].
	editorsPresenter layout: box
]
