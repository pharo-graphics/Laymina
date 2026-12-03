"
I lay out each connected component of a level with one layout (`componentLayout`), then place the components with another layout (`arrangementLayout`), each component seen as one box enclosing its nodes. A graph made of several unrelated parts can so get, for instance, a tree per part and a flow of trees. See `LmGroupingLayout` for how the components are arranged.

```
   components:  {a-b-c}  {d-e}  {f}

   each laid out with componentLayout, then placed as boxes
   with arrangementLayout:
     +-------+   +-----+   +---+
     | a     |   | d   |   | f |
     | |\    |   | |   |   +---+
     | b c   |   | e   |
     +-------+   +-----+
```

## Examples

```
LmComponentsLayout exampleTreesInFlow.
LmBlocGraphBuilder exampleComponents.
LmBlocGraphBuilder exampleComponentsLarge
```

## Design Rationale

- **A combinator of layouts.** I place nothing myself: any layout can place the nodes of a component, and any layout can place the boxes. I am the first layout whose parameters are layouts; tools edit them through `LmParameterBuilder>>layout:`.
- **Components are connected components** (`LmLevel>>components`, edges taken in both directions), in the order of their first node. Unlike `LmComponentPacker`, which the force and layered layouts use inside themselves with a fixed left-to-right packing, I let the user choose how the components are arranged.

## Usage

1. Users create me (`LmComponentsLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `componentLayout` (a new `LmTreeLayout`): places the nodes of each component.
	- `arrangementLayout` (a new `LmFlowLayout`): places the components.
3. Each new instance gets its own default layouts, so changing the nested layout of one instance never changes another. I keep no state between two calls of `place:`.

## Implementation Notes

1. **Components** (`place:`): `LmLevel>>components` splits the level; `componentLayout` places each one alone, in its own coordinates.
2. **Arrangement**: `LmGroupingLayout>>arrange:on:` places one box per component and moves each component to its box.

Costs: the component layout on each component, plus the arrangement layout on as many nodes as components.

## Invariants and Assumptions

- Components never overlap when the arrangement layout does not overlap boxes.
"
Class {
	#name : 'LmComponentsLayout',
	#superclass : 'LmGroupingLayout',
	#instVars : [
		'componentLayout'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmComponentsLayout class >> description [

	^ 'Lays out each connected component with a layout of its own, then places the components with another layout, each component as one box.'
]

{ #category : 'examples' }
LmComponentsLayout class >> exampleTreesInFlow [
	"Inspect a graph of two components (a cyclic graph from #a and a single edge from #x) laid out as two trees side by side."

	<example>
	| graph |
	graph := self notATreeGraph.
	graph layout: self instanceTreesInFlow.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmComponentsLayout class >> instanceTreesInFlow [
	"A components layout placing each component as a tree and the trees in a flow, 30 apart."

	<sampleInstance>
	^ self new
		  componentLayout: LmTreeLayout new;
		  arrangementLayout: (LmFlowLayout new
			   gap: 30;
			   yourself);
		  yourself
]

{ #category : 'describing' }
LmComponentsLayout class >> layoutName [

	^ 'Components'
]

{ #category : 'describing' }
LmComponentsLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder layout: #componentLayout)
		label: 'Component layout';
		default: LmTreeLayout new;
		help: 'Places the nodes of each connected component.'.
	(aBuilder layout: #arrangementLayout)
		label: 'Arrangement layout';
		default: LmFlowLayout new;
		help: 'Places the components, each seen as a box enclosing its nodes.'
]

{ #category : 'private - demo' }
LmComponentsLayout class >> sampleLayout [

	^ self new
		  componentLayout: (LmTreeLayout new
			   horizontalGap: 10;
			   verticalGap: 30;
			   yourself);
		  arrangementLayout: (LmFlowLayout new
			   gap: 30;
			   maximumLength: 1200;
			   yourself);
		  yourself
]

{ #category : 'samples' }
LmComponentsLayout class >> sampleMedium [
	"Answer the class hierarchies of Laymina, single classes included."

	^ self sampleOn: (self classHierarchyOf: ('Laymina' asPackage definedClasses asArray sorted: [ :a :b | a name <= b name ]))
]

{ #category : 'samples' }
LmComponentsLayout class >> sampleSmall [
	"Answer three small class hierarchies of Laymina: routers, containers and tree runs."

	^ self sampleOn: (self classHierarchyOf: {
		   LmRouter.
		   LmStraightRouter.
		   LmPolylineRouter.
		   LmNodeContainer.
		   LmGraph.
		   LmNode.
		   LmTreeLayoutRun.
		   LmClusterTreeLayoutRun.
		   LmNonLayeredTreeLayoutRun })
]

{ #category : 'accessing' }
LmComponentsLayout >> componentLayout [

	^ componentLayout
]

{ #category : 'accessing' }
LmComponentsLayout >> componentLayout: aLayout [

	componentLayout := aLayout
]

{ #category : 'initialization' }
LmComponentsLayout >> initialize [

	super initialize.
	componentLayout := LmTreeLayout new.
	arrangementLayout := LmFlowLayout new
]

{ #category : 'placing' }
LmComponentsLayout >> place: aLevel [
	"Place each connected component of aLevel with the component layout, then move each one where the arrangement layout puts its box."

	^ self arrange: (aLevel components collect: [ :each | componentLayout place: each ]) on: aLevel
]
